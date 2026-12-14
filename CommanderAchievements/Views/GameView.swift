import SwiftUI
import SwiftData
import UIKit

private let achievementCompletedNotification = Notification.Name("AchievementCompletedNotification")
private let achievementCompletedPointsUserInfoKey = "points"
private let achievementCompletedPlayerIDUserInfoKey = "playerID"

private struct CompletionKey: Hashable {
    let achievementID: String
    let playerID: String
}

public struct GameView: View {
    @State private var showingSettingsSheet: Bool = false
    @State private var hasLoadedAchievements: Bool = false
    @State private var currentGameAchievementIDs: Set<String> = []
    @State private var activeScoringPlayerID: String? = nil

    @ObservedObject private var gameViewModel: GameViewModel
    @Query(sort: \CompletedAchievementEntity.completedAt) private var completedAchievementEntities: [CompletedAchievementEntity]
    @Query(sort: \AchievementEntity.title) private var savedAchievementEntities: [AchievementEntity]
    @Environment(\.modelContext) private var modelContext: ModelContext
    @Environment(\.dismiss) private var dismiss

    // Builds the view model and seeds it with local player names passed in from game setup.
    init(initialPlayerNames: [String] = []) {
        let viewModel = GameViewModel()
        viewModel.players = initialPlayerNames.map { Player(name: $0) }
        _gameViewModel = ObservedObject(wrappedValue: viewModel)
    }

    private var completionChangeTrackingIDs: [String] {
        completedAchievementEntities.map(\.completionID).sorted()
    }

    private var areAllCurrentGameAchievementsCompleted: Bool {
        guard !currentGameAchievementIDs.isEmpty else { return false }
        let playerIDs = Set(displayedPlayers.compactMap(\.id).filter { !$0.isEmpty })
        guard !playerIDs.isEmpty else { return false }

        let completedPairs = Set(completedAchievementEntities.map {
            CompletionKey(achievementID: $0.id, playerID: $0.playerID)
        })

        return currentGameAchievementIDs.allSatisfy { achievementID in
            playerIDs.allSatisfy { playerID in
                completedPairs.contains(CompletionKey(achievementID: achievementID, playerID: playerID))
            }
        }
    }

    private var savedAchievements: [CompletedAchievementEntity] {
        completedAchievementEntities.sorted { $0.completedAt > $1.completedAt }
    }

    private var displayedPlayers: [Player] {
        Array(gameViewModel.players.prefix(6))
    }

    private var leftPlayers: [Player] {
        Array(displayedPlayers.prefix(3))
    }

    private var rightPlayers: [Player] {
        Array(displayedPlayers.dropFirst(3).prefix(3))
    }

    private var displayedPlayerIDs: [String] {
        displayedPlayers.compactMap(\.id)
    }

    private var activeScoringPlayerName: String {
        guard let activeScoringPlayerID,
              let player = gameViewModel.players.first(where: { $0.id == activeScoringPlayerID }) else {
            return "No Active Player"
        }
        let trimmedName = player.playerName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmedName.isEmpty ? "Unnamed Player" : trimmedName
    }

    // Tracks the current visible achievement ids so completion logic knows what belongs to this game set.
    @MainActor
    private func updateCurrentGameAchievementIDs() {
        currentGameAchievementIDs = Set(gameViewModel.achievements.map(\.id))
    }

    // Removes achievements from the active list only after every displayed player has completed them.
    @MainActor
    private func removeCompletedAchievementsFromActiveList() {
        let playerIDs = Set(displayedPlayers.compactMap(\.id).filter { !$0.isEmpty })
        guard !playerIDs.isEmpty else { return }

        let completedPairs = Set(completedAchievementEntities.map {
            CompletionKey(achievementID: $0.id, playerID: $0.playerID)
        })
        gameViewModel.achievements.removeAll { achievement in
            playerIDs.allSatisfy { playerID in
                completedPairs.contains(CompletionKey(achievementID: achievement.id, playerID: playerID))
            }
        }
    }

    // Keeps the scoring-player selection valid when players change or when the view first loads.
    @MainActor
    private func normalizeActiveScoringPlayerSelection() {
        if let activeScoringPlayerID,
           gameViewModel.players.contains(where: { $0.id == activeScoringPlayerID }) {
            return
        }
        activeScoringPlayerID = displayedPlayers.first?.id
    }

    // Clears persisted completion records so completion state only applies to the current active game set.
    @MainActor
    private func resetCompletedAchievementStatus() {
        for entity in completedAchievementEntities {
            modelContext.delete(entity)
        }

        do {
            try modelContext.save()
        } catch {
            print("Failed to reset completed achievement status: \(error)")
        }
    }

    // Fetches achievements from the view model, optionally randomizes them, and refreshes local active state.
    private func fetchAndReplaceAchievements(randomizeSelection: Bool = false, resetCompletionStatus: Bool = false) async throws {
        await MainActor.run {
            if resetCompletionStatus {
                resetCompletedAchievementStatus()
            }
        }

        try await gameViewModel.fetchAndReplaceAchievements(using: modelContext, randomizeSelection: randomizeSelection)
        await MainActor.run {
            updateCurrentGameAchievementIDs()
            removeCompletedAchievementsFromActiveList()
        }
    }

    // Plays a light tap haptic when selecting achievement rows.
    private func playTapHaptic() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred(intensity: 0.8)
    }

    // Generates a stable accent color per player id so each row keeps a consistent color identity.
    private func colorForPlayer(id: String) -> Color {
        // Deterministic hue based on player id so colors feel random but stay stable.
        let hash = UInt(bitPattern: id.hashValue)
        let hue = Double(hash % 360) / 360.0
        return Color(hue: hue, saturation: 0.62, brightness: 0.95)
    }

    // Converts a persisted completed-achievement entity into the display model.
    private func makeAchievement(from completed: CompletedAchievementEntity) -> Achievement {
        Achievement(
            id: completed.id,
            title: completed.title.isEmpty ? completed.id : completed.title,
            description: completed.achievementDescription,
            rarity: completed.rarity,
            category: completed.category,
            points: completed.points
        )
    }

    // Resolves a readable player name for a stored player id used in completion records.
    private func scoringPlayerName(for playerID: String) -> String {
        let trimmedPlayerID = playerID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedPlayerID.isEmpty else { return "Unknown Player" }

        if let player = gameViewModel.players.first(where: { $0.id == trimmedPlayerID }) {
            let trimmedName = player.playerName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return trimmedName.isEmpty ? "Unnamed Player" : trimmedName
        }

        return "Player"
    }

    // Applies newly earned achievement points to the intended player, with a safe fallback.
    @MainActor
    private func addCompletedAchievementPoints(_ points: Int, preferredPlayerID: String?) {
        guard points > 0 else { return }

        if let preferredPlayerID, !preferredPlayerID.isEmpty,
           let index = gameViewModel.players.firstIndex(where: { $0.id == preferredPlayerID }) {
            gameViewModel.players[index].pointsEarned = (gameViewModel.players[index].pointsEarned ?? 0) + points
            return
        }

        // Fallback so in-game scoring still updates even when API IDs don't match local player IDs.
        if let firstIndex = gameViewModel.players.indices.first {
            gameViewModel.players[firstIndex].pointsEarned = (gameViewModel.players[firstIndex].pointsEarned ?? 0) + points
        }
    }

    private var activeAchievements: [Achievement] {
        gameViewModel.achievements
    }

    private func makeAchievement(from saved: AchievementEntity) -> Achievement {
        Achievement(
            id: saved.id,
            title: saved.title,
            description: saved.achievementDescription,
            rarity: saved.rarity,
            category: saved.category,
            points: saved.points,
            reward: saved.reward
        )
    }

    // Replaces active achievements with a random set sourced from locally saved achievements.
    @MainActor
    private func replaceActiveAchievementsFromSavedPool() {
        resetCompletedAchievementStatus()

        let savedPool = savedAchievementEntities.map(makeAchievement(from:))
        guard !savedPool.isEmpty else {
            gameViewModel.achievements = []
            currentGameAchievementIDs = []
            return
        }

        let currentIDs = Set(gameViewModel.achievements.map(\.id))
        let differentCandidates = savedPool.filter { !currentIDs.contains($0.id) }
        let sourcePool = differentCandidates.count >= 3 ? differentCandidates : savedPool
        let nextSet = Array(sourcePool.shuffled().prefix(min(3, sourcePool.count)))

        gameViewModel.achievements = nextSet
        updateCurrentGameAchievementIDs()
        removeCompletedAchievementsFromActiveList()
    }

    // Builds completion text for an achievement row, prioritizing the active scoring player when available.
    private func completionStatusText(for achievement: Achievement) -> String? {
        let records = completedAchievementEntities.filter { $0.id == achievement.id }
        guard !records.isEmpty else { return nil }

        let activePlayerID = activeScoringPlayerID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !activePlayerID.isEmpty,
           records.contains(where: { $0.playerID == activePlayerID }) {
            return "Completed by \(scoringPlayerName(for: activePlayerID))"
        }

        let names = Array(Set(records.map { scoringPlayerName(for: $0.playerID) })).sorted()
        guard !names.isEmpty else { return "Completed" }
        return "Completed by \(names.joined(separator: ", "))"
    }

    // Renders the achievements panel, including scoring-player selection and navigation to detail cards.
    @ViewBuilder
    private func achievementsColumn() -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Achievements")
                .font(.title2.bold())

            if activeAchievements.isEmpty {
                Text("No active achievements loaded yet.")
                    .foregroundStyle(.secondary)
            } else {
                if !displayedPlayers.isEmpty {
                    Menu {
                        ForEach(displayedPlayers.indices, id: \.self) { idx in
                            let player = displayedPlayers[idx]
                            let playerID = player.id ?? ""
                            let trimmedName = player.playerName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                            let playerName = trimmedName.isEmpty ? "Unnamed Player" : trimmedName

                            Button {
                                activeScoringPlayerID = playerID
                            } label: {
                                if activeScoringPlayerID == playerID {
                                    Label(playerName, systemImage: "checkmark")
                                } else {
                                    Text(playerName)
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "person.crop.circle.badge.checkmark")
                            Text("Scoring: \(activeScoringPlayerName)")
                                .lineLimit(1)
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.down")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                        .padding(.horizontal, 12)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(Color.accentColor.opacity(0.65), lineWidth: 1.5)
                        )
                    }
                    .menuStyle(.button)
                }

                ForEach(activeAchievements, id: \.id) { achievement in
                    NavigationLink {
                        AchievementDetailView(
                            achievement: achievement,
                            opponents: displayedPlayers,
                            scoringPlayerID: activeScoringPlayerID
                        )
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(achievement.title)
                                    .font(.headline)

                                Spacer(minLength: 0)

                                if let completionStatus = completionStatusText(for: achievement) {
                                    Label("Completed", systemImage: "checkmark.circle.fill")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.green)
                                        .labelStyle(.iconOnly)
                                        .accessibilityLabel(completionStatus)
                                }
                            }

                            if let completionStatus = completionStatusText(for: achievement) {
                                Text(completionStatus)
                                    .font(.caption)
                                    .foregroundStyle(.green)
                                    .lineLimit(1)
                            }

                            if !achievement.description.isEmpty {
                                Text(achievement.description)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }

                            HStack(spacing: 8) {
                                if !achievement.category.isEmpty {
                                    Text(achievement.category)
                                }
                                if !achievement.rarity.isEmpty {
                                    Text("- \(achievement.rarity)")
                                }
                                Text("- \(achievement.points) pts")
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(.regularMaterial)
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.white.opacity(0.35), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.18), radius: 3, x: 0, y: 1)
                    }
                    .buttonStyle(AchievementRowPressStyle())
                    .simultaneousGesture(TapGesture().onEnded { playTapHaptic() })
                }
            }
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(16)
        .shadow(radius: 3, y: 1)
    }

    // Renders one players column section (left/right in landscape, single column in portrait).
    @ViewBuilder
    private func playersColumn(title: String, players: [Player], maxRows: Int, isLandscapeLayout: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.bold())

            ForEach(0..<maxRows, id: \.self) { idx in
                if players.indices.contains(idx) {
                    let player = players[idx]
                    PlayerRow(entry: player)
                        .padding(.leading, 8)
                }
            }
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(16)
        .shadow(radius: 3, y: 1)
    }

    public var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                let isLandscape = geometry.size.width > geometry.size.height
                let landscapeMaxWidth = geometry.size.width / 3
                let landscapePlayerWidth = max(220, geometry.size.width * 0.22)
                let portraitTopSpacing: CGFloat = 56
                let landscapeTopSpacing: CGFloat = 20
                let topSpacing = isLandscape ? landscapeTopSpacing : portraitTopSpacing

                ScrollView {
                    if isLandscape {
                        HStack(alignment: .top, spacing: 20) {
                            playersColumn(title: "Players 1 - 3", players: leftPlayers, maxRows: 3, isLandscapeLayout: true)
                                .frame(width: landscapePlayerWidth)

                            achievementsColumn()
                                .frame(maxWidth: landscapeMaxWidth, alignment: .leading)

                            playersColumn(title: "Players 4 - 6", players: rightPlayers, maxRows: 3, isLandscapeLayout: true)
                                .frame(width: landscapePlayerWidth)
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.horizontal, 20)
                        .padding(.top, topSpacing)
                        .padding(.bottom, 16)
                    } else {
                        VStack(spacing: 20) {
                            achievementsColumn()
                                .frame(maxWidth: .infinity, alignment: .leading)

                            playersColumn(title: "Players", players: displayedPlayers, maxRows: 6, isLandscapeLayout: false)
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.horizontal, 20)
                        .padding(.top, topSpacing)
                        .padding(.bottom, 16)
                    }
                }
            }
            .task {
                guard !hasLoadedAchievements else { return }
                hasLoadedAchievements = true
                do {
                    await MainActor.run {
                        resetCompletedAchievementStatus()
                    }
                    try await gameViewModel.fetchRandomGameAchievements(using: modelContext)
                    await MainActor.run {
                        updateCurrentGameAchievementIDs()
                        removeCompletedAchievementsFromActiveList()
                        normalizeActiveScoringPlayerSelection()
                    }
                } catch {
                    hasLoadedAchievements = false
                    print("Failed to fetch achievements on appear: \(error)")
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Label("Home", systemImage: "house.fill")
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 12) {
                        // Refresh achievements from local saved data and replace the active set.
                        Button {
                            Task { @MainActor in
                                replaceActiveAchievementsFromSavedPool()
                            }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }

                        Button {
                            showingSettingsSheet = true
                        } label: {
                            Image(systemName: "gearshape.fill")
                        }
                    }
                }
            }
            .sheet(isPresented: $showingSettingsSheet) {
                NavigationStack {
                    Form {
                        Section(header: Text("Settings")) {
                            Text("No configurable game settings yet.")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .navigationTitle("Settings")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") { showingSettingsSheet = false }
                        }
                    }
                }
            }
            .onChange(of: completionChangeTrackingIDs) { _, _ in
                Task { @MainActor in
                    removeCompletedAchievementsFromActiveList()
                    if areAllCurrentGameAchievementsCompleted {
                        do {
                            try await fetchAndReplaceAchievements(randomizeSelection: true, resetCompletionStatus: true)
                        } catch {
                            print("Failed to fetch next achievements after completion: \(error)")
                        }
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: achievementCompletedNotification)) { notification in
                let points = notification.userInfo?[achievementCompletedPointsUserInfoKey] as? Int ?? 0
                let preferredPlayerID = notification.userInfo?[achievementCompletedPlayerIDUserInfoKey] as? String
                Task { @MainActor in
                    addCompletedAchievementPoints(points, preferredPlayerID: preferredPlayerID)
                }
            }
            .onChange(of: displayedPlayerIDs) { _, _ in
                Task { @MainActor in
                    normalizeActiveScoringPlayerSelection()
                }
            }
        }
    }
}

#Preview {
    GameView(initialPlayerNames: previewPlayerNames)
        .modelContainer(previewModelContainer)
}

private var previewPlayerNames: [String] {
    ["Alyssa", "Derek", "Nadia", "Marcus", "Priya", "Ethan"]
}

private var previewModelContainer: ModelContainer {
    let container = try! ModelContainer(
        for: AchievementEntity.self,
        CompletedAchievementEntity.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )

    let context = ModelContext(container)
    let samplePool: [CompletedAchievementEntity] = [
        CompletedAchievementEntity(id: "ach-001", title: "First Blood", achievementDescription: "Deal combat damage first.", rarity: "Common", category: "Combat", points: 2),
        CompletedAchievementEntity(id: "ach-002", title: "Big Mana", achievementDescription: "Produce 10 mana in one turn.", rarity: "Rare", category: "Ramp", points: 4),
        CompletedAchievementEntity(id: "ach-003", title: "Control Freak", achievementDescription: "Counter three spells in one game.", rarity: "Uncommon", category: "Control", points: 3),
        CompletedAchievementEntity(id: "ach-004", title: "Grave Value", achievementDescription: "Return five cards from graveyard.", rarity: "Rare", category: "Recursion", points: 4),
        CompletedAchievementEntity(id: "ach-005", title: "Token Swarm", achievementDescription: "Create 12 or more creature tokens.", rarity: "Mythic", category: "Tokens", points: 6)
    ]

    for achievement in samplePool.prefix(3) {
        context.insert(achievement)
    }

    return container
}
