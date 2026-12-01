cd import SwiftUI
import _SwiftData_SwiftUI
import UIKit

public struct GameView: View {
    @State private var showingSettingsSheet: Bool = false
    @State private var hasLoadedAchievements: Bool = false
    @State private var isStartingNewGame: Bool = false
    @State private var currentGameAchievementIDs: Set<String> = []
    @State private var selectedAchievement: CompletedAchievementEntity?
    @State private var showingAchievementDetails: Bool = false

    @ObservedObject private var gameViewModel: GameViewModel
    @Query(sort: \CompletedAchievementEntity.completedAt) private var completedAchievementEntities: [CompletedAchievementEntity]
    @Environment(\.modelContext) private var modelContext: ModelContext

    init(initialPlayerNames: [String] = []) {
        let viewModel = GameViewModel()
        viewModel.players = initialPlayerNames.map { Player(name: $0) }
        _gameViewModel = ObservedObject(wrappedValue: viewModel)
    }

    private var completedAchievementIDs: [String] {
        completedAchievementEntities.map(\.id).sorted()
    }

    private var areAllCurrentGameAchievementsCompleted: Bool {
        guard !currentGameAchievementIDs.isEmpty else { return false }
        let completedIDs = Set(completedAchievementIDs)
        return currentGameAchievementIDs.isSubset(of: completedIDs)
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

    @MainActor
    private func updateCurrentGameAchievementIDs() {
        currentGameAchievementIDs = Set(gameViewModel.achievements.map(\.id))
    }

    @MainActor
    private func removeCompletedAchievementsFromActiveList() {
        let completedIDs = Set(completedAchievementEntities.map(\.id))
        gameViewModel.achievements.removeAll { completedIDs.contains($0.id) }
    }

    @MainActor
    private func resetGameValuesForNewGame() {
        gameViewModel.players = []
        currentGameAchievementIDs = []
    }

    private func startNewGame() {
        Task {
            isStartingNewGame = true
            resetGameValuesForNewGame()
            do {
                try await fetchAndReplaceAchievements(randomizeSelection: true)
            } catch {
                print("Failed to start new game: \(error)")
            }
            isStartingNewGame = false
        }
    }

    private func fetchAndReplaceAchievements(randomizeSelection: Bool = false) async throws {
        try await gameViewModel.fetchAndReplaceAchievements(using: modelContext, randomizeSelection: randomizeSelection)
        await MainActor.run {
            updateCurrentGameAchievementIDs()
            removeCompletedAchievementsFromActiveList()
        }
    }

    private func playTapHaptic() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred(intensity: 0.8)
    }

    private static let detailsDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    private func colorForPlayer(id: String) -> Color {
        // Deterministic hue based on player id so colors feel random but stay stable.
        let hash = UInt(bitPattern: id.hashValue)
        let hue = Double(hash % 360) / 360.0
        return Color(hue: hue, saturation: 0.62, brightness: 0.95)
    }

    private func achievementDetailsText(for achievement: CompletedAchievementEntity) -> String {
        let title = achievement.title.isEmpty ? achievement.id : achievement.title
        let description = achievement.achievementDescription.isEmpty ? "No description available." : achievement.achievementDescription
        let category = achievement.category.isEmpty ? "Uncategorized" : achievement.category
        let rarity = achievement.rarity.isEmpty ? "Unknown" : achievement.rarity
        let completedAt = Self.detailsDateFormatter.string(from: achievement.completedAt)

        return "\(title)\n\n\(description)\n\nCategory: \(category)\nRarity: \(rarity)\nPoints: \(achievement.points)\nCompleted: \(completedAt)"
    }

    @ViewBuilder
    private func achievementsColumn() -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Achievements")
                .font(.title2.bold())

            if savedAchievements.isEmpty {
                Text("No saved achievements yet.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(savedAchievements, id: \.id) { achievement in
                    Button {
                        playTapHaptic()
                        selectedAchievement = achievement
                        showingAchievementDetails = true
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(achievement.title.isEmpty ? achievement.id : achievement.title)
                                .font(.headline)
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
                }
            }
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(16)
        .shadow(radius: 3, y: 1)
    }

    @ViewBuilder
    private func playerRow(_ name: String, accent: Color) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2)
                .fill(accent)
                .frame(width: 6)
            Image(systemName: "person.fill")
                .foregroundStyle(.secondary)
            Text(name)
                .font(.headline)
                .foregroundStyle(.primary)
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(.regularMaterial)
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(accent.opacity(0.65), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.18), radius: 3, x: 0, y: 1)
    }

    @ViewBuilder
    private func playersColumn(title: String, players: [Player], maxRows: Int, isLandscapeLayout: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.bold())

            ForEach(0..<maxRows, id: \.self) { idx in
                if players.indices.contains(idx) {
                    let player = players[idx]
                    OpponentRowView(entry: player, didChange: { newDamage in
                        if let index = gameViewModel.players.firstIndex(where: { $0.id == player.id }) {
                            gameViewModel.players[index].damageDealt = newDamage
                        }
                    }, oppenents: players.filter { $0.id != player.id }, isLandscapeLayout: isLandscapeLayout)
                    .padding(.leading, 8)
                } else {
                    playerRow("Open Slot", accent: .gray.opacity(0.45))
                        .opacity(0.65)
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
                    try await fetchAndReplaceAchievements(randomizeSelection: true)
                } catch {
                    hasLoadedAchievements = false
                    print("Failed to fetch achievements on appear: \(error)")
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        startNewGame()
                    } label: {
                        if isStartingNewGame {
                            ProgressView()
                        } else {
                            Text("New Game")
                        }
                    }
                    .disabled(isStartingNewGame)
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 12) {
                        // Refresh achievements assigned to the current player using the shared helper
                        Button {
                            Task {
                                do {
                                    try await fetchAndReplaceAchievements(randomizeSelection: false)
                                } catch {
                                    print("Failed to refresh achievements: \(error)")
                                }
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
            .onChange(of: completedAchievementIDs) { _, _ in
                Task { @MainActor in
                    removeCompletedAchievementsFromActiveList()
                    if areAllCurrentGameAchievementsCompleted {
                        do {
                            try await fetchAndReplaceAchievements(randomizeSelection: true)
                        } catch {
                            print("Failed to fetch next achievements after completion: \(error)")
                        }
                    }
                }
            }
            .confirmationDialog(
                "Achievement Details",
                isPresented: $showingAchievementDetails,
                titleVisibility: .visible,
                presenting: selectedAchievement
            ) { _ in
                Button("Done", role: .cancel) {
                    selectedAchievement = nil
                }
            } message: { achievement in
                Text(achievementDetailsText(for: achievement))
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
