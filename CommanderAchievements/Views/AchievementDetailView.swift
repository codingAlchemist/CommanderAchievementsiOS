import SwiftUI
import SwiftData
import UIKit

private let achievementCompletedNotification = Notification.Name("AchievementCompletedNotification")
private let achievementCompletedPointsUserInfoKey = "points"
private let achievementCompletedPlayerIDUserInfoKey = "playerID"

public struct AchievementDetailView: View {
    @State private var didCopyScoringName: Bool = false
    @State private var cardFlipDegrees: Double = 0
    @State private var isCompletingAchievement: Bool = false

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \CompletedAchievementEntity.completedAt) private var completedAchievementEntities: [CompletedAchievementEntity]
    @Query(sort: \AchievementEntity.title) private var achievementEntities: [AchievementEntity]

    private let player = PlayerManager.shared.getPlayerFromPreferences()
    let achievement: Achievement
    var opponents: [Player]
    let scoringPlayerID: String?

    public init(achievement: Achievement, opponents: [Player] = [], scoringPlayerID: String? = nil) {
        self.achievement = achievement
        self.opponents = opponents
        self.scoringPlayerID = scoringPlayerID
    }

    private var selectedScoringPlayerID: String {
        let preferredID = scoringPlayerID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !preferredID.isEmpty {
            return preferredID
        }
        return player?.id?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private var scoringPlayerDisplayName: String {
        guard !selectedScoringPlayerID.isEmpty else { return "Unknown Player" }

        if let opponent = opponents.first(where: { $0.id == selectedScoringPlayerID }) {
            let trimmed = opponent.playerName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return trimmed.isEmpty ? "Unnamed Player" : trimmed
        }

        if player?.id == selectedScoringPlayerID {
            let trimmed = player?.playerName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return trimmed.isEmpty ? "Unnamed Player" : trimmed
        }

        return "Player"
    }

    private var navScoringSubtitle: String {
        didCopyScoringName ? "Copied" : "Scoring: \(scoringPlayerDisplayName)"
    }

    private var isAchievementCompleted: Bool {
        completedAchievementEntities.contains {
            $0.id == achievement.id && $0.playerID == selectedScoringPlayerID
        }
    }

    private var completionRecordsForAchievement: [CompletedAchievementEntity] {
        completedAchievementEntities
            .filter { $0.id == achievement.id }
            .sorted { $0.completedAt < $1.completedAt }
    }

    private var completedByDisplayNames: [String] {
        completionRecordsForAchievement.compactMap { record in
            let playerID = record.playerID.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !playerID.isEmpty else { return nil }

            if let opponent = opponents.first(where: { $0.id == playerID }) {
                let trimmedName = opponent.playerName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return trimmedName.isEmpty ? "Unnamed Player" : trimmedName
            }

            if player?.id == playerID {
                let trimmedName = player?.playerName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return trimmedName.isEmpty ? "Unnamed Player" : trimmedName
            }

            return "Player"
        }
    }

    private var completionSummaryText: String {
        let uniqueNames = Array(Set(completedByDisplayNames)).sorted()
        guard !uniqueNames.isEmpty else { return "Completed" }
        return "Completed by: \(uniqueNames.joined(separator: ", "))"
    }

    private var rewardDisplayText: String {
        achievement.reward.isEmpty ? "No reward listed for this achievement." : achievement.reward
    }

    private var isRunningInPreview: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    private func copyScoringPlayerName() {
        UIPasteboard.general.string = scoringPlayerDisplayName
        let feedback = UINotificationFeedbackGenerator()
        feedback.prepare()
        feedback.notificationOccurred(.success)
        didCopyScoringName = true

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            didCopyScoringName = false
        }
    }

    @MainActor
    private func animateFlipToReward() {
        // Force a clean start angle so the full front-to-back turn is always visible.
        if cardFlipDegrees >= 180 {
            cardFlipDegrees = 0
        }

        withAnimation(.easeInOut(duration: 0.9)) {
            cardFlipDegrees = 180
        }

        let feedback = UIImpactFeedbackGenerator(style: .medium)
        feedback.prepare()
        feedback.impactOccurred(intensity: 0.85)
    }

    @MainActor
    private func animateFlipToFront() {
        withAnimation(.easeInOut(duration: 0.45)) {
            cardFlipDegrees = 0
        }
    }

    @MainActor
    private func completeFlipAndDismiss() async {
        // Keep the detail view visible after the flip; user exits with back navigation.
        isCompletingAchievement = false
    }

    @MainActor
    private func handleCompletionFailure(_ error: Error) {
        isCompletingAchievement = false
        animateFlipToFront()
        print("Failed to complete achievement locally: \(error)")
    }

    @MainActor
    public func completeAchievement() async {
        guard !isAchievementCompleted, !isCompletingAchievement else { return }
        isCompletingAchievement = true
        animateFlipToReward()

        do {
            NotificationCenter.default.post(
                name: achievementCompletedNotification,
                object: achievement.id,
                userInfo: [
                    achievementCompletedPointsUserInfoKey: achievement.points,
                    achievementCompletedPlayerIDUserInfoKey: selectedScoringPlayerID
                ]
            )

            if !completedAchievementEntities.contains(where: {
                $0.id == achievement.id && $0.playerID == selectedScoringPlayerID
            }) {
                let completed = CompletedAchievementEntity(
                    id: achievement.id,
                    playerID: selectedScoringPlayerID,
                    title: achievement.title,
                    achievementDescription: achievement.description,
                    rarity: achievement.rarity,
                    category: achievement.category,
                    reward: achievement.reward,
                    points: achievement.points
                )
                modelContext.insert(completed)
                try modelContext.save()
            }

            await completeFlipAndDismiss()
        } catch {
            handleCompletionFailure(error)
        }
    }

    private var normalizedFlipDegrees: Double {
        let value = cardFlipDegrees.truncatingRemainder(dividingBy: 360)
        return value >= 0 ? value : value + 360
    }

    private var showsFrontFace: Bool {
        normalizedFlipDegrees < 90 || normalizedFlipDegrees > 270
    }

    public var body: some View {
        VStack(spacing: 28) {
            ZStack {
                VStack(spacing: 8) {
                    Text(achievement.title)
                        .font(.largeTitle.weight(.bold))
                        .foregroundColor(.primary)
                    Text(achievement.rarity)
                        .font(.headline)
                        .foregroundColor(.secondary)

                    Text(achievement.description)
                        .font(.title3)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 8)

                    HStack(spacing: 24) {
                        VStack {
                            Image(systemName: "star.fill")
                                .foregroundColor(.yellow)
                            Text("\(achievement.points) Points")
                                .font(.headline)
                        }

                        VStack {
                            Image(systemName: "tag")
                                .foregroundColor(.blue)
                            Text(achievement.category.capitalized)
                                .font(.headline)
                        }
                    }
                    .padding(.top, 6)
                }
                .frame(maxWidth: .infinity)
                .padding(20)
                .background(.thinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .opacity(showsFrontFace ? 1 : 0)
                .rotation3DEffect(
                    .degrees(cardFlipDegrees),
                    axis: (x: 0, y: 1, z: 0),
                    perspective: 0.8
                )

                VStack(spacing: 10) {
                    Text("Reward Unlocked")
                        .font(.title2.bold())
                    Text(rewardDisplayText)
                        .font(.title3)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(20)
                .background(.thinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .opacity(showsFrontFace ? 0 : 1)
                .rotation3DEffect(
                    .degrees(cardFlipDegrees + 180),
                    axis: (x: 0, y: 1, z: 0),
                    perspective: 0.8
                )
            }
            .compositingGroup()
            .padding(.top, 32)

            Label("Scoring Player: \(scoringPlayerDisplayName)", systemImage: "person.crop.circle.badge.checkmark")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.thinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 10))

            if !completionRecordsForAchievement.isEmpty {
                Label(completionSummaryText, systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.thinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            Button {
                Task {
                    await completeAchievement()
                }
            } label: {
                Text(isAchievementCompleted ? "Achievement Completed" : (isCompletingAchievement ? "Completing..." : "Complete Achievement"))
                    .font(.headline)
            }
            .buttonStyle(AppButtonStyle())
            .disabled(isAchievementCompleted || isCompletingAchievement)
            .opacity(isAchievementCompleted ? 0.65 : 1.0)

            Spacer()
        }
        .padding()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) {
                    Text("Achievement")
                        .font(.headline)

                    Button {
                        copyScoringPlayerName()
                    } label: {
                        Text(navScoringSubtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        AchievementDetailView(
            achievement: previewAchievement,
            opponents: previewOpponents,
            scoringPlayerID: previewOpponents.first?.id
        )
    }
    .modelContainer(previewModelContainer)
}

private var previewAchievement: Achievement {
    Achievement(
        id: "ach-preview-001",
        title: "Arcane Burst",
        description: "Cast five noncreature spells in one turn.",
        rarity: "Rare",
        category: "Spells",
        points: 4
    )
}

private var previewOpponents: [Player] {
    [
        Player(id: "player-1", playerName: "Alyssa", damageDealt: 8, pointsEarned: 2),
        Player(id: "player-2", playerName: "Derek", damageDealt: 5, pointsEarned: 1),
        Player(id: "player-3", playerName: "Nadia", damageDealt: 3, pointsEarned: 0)
    ]
}

private var previewModelContainer: ModelContainer {
    let container = try! ModelContainer(
        for: AchievementEntity.self,
        CompletedAchievementEntity.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )

    let context = ModelContext(container)
    context.insert(
        CompletedAchievementEntity(
            id: "ach-preview-001",
            playerID: "player-2",
            title: "Arcane Burst",
            achievementDescription: "Cast five noncreature spells in one turn.",
            rarity: "Rare",
            category: "Spells",
            points: 4
        )
    )

    return container
}
