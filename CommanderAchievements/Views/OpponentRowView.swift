import SwiftUI

struct OpponentRowView: View {
    private struct CommanderTarget: Identifiable {
        let id: String
        let opponentName: String
        let commander: String
    }

    private struct CommanderGroup: Identifiable {
        let id: String
        let name: String
        let targets: [CommanderTarget]
    }

    let entry: Player
    var didChange: (Int) -> Void
    var displayName: String { (entry.playerName?.isEmpty ?? true) ? "Unnamed Player" : (entry.playerName ?? "Unnamed Player") }
    var damage: Int { entry.damageDealt ?? 0 }
    var oppenents: [Player] = []
    var isLandscapeLayout: Bool = false
    var accent: Color { colorForPlayer(id: entry.id ?? "") }
    @State private var showCommanderDamageSheet = false
    @State private var commanderDamageValues: [String: Int] = [:]
    
    private func colorForPlayer(id: String) -> Color {
        // Deterministic hue based on player id so colors feel random but stay stable.
        let hash = UInt(bitPattern: id.hashValue)
        let hue = Double(hash % 360) / 360.0
        return Color(hue: hue, saturation: 0.62, brightness: 0.95)
    }

    private func opponentName(for opponent: Player) -> String {
        opponent.discordUsername?.isEmpty == false ? (opponent.discordUsername ?? "") : "Unknown opponent"
    }

    private func opponentKey(for opponent: Player) -> String {
        if let id = opponent.id, !id.isEmpty { return id }
        return opponentName(for: opponent)
    }

    private var commanderTargets: [CommanderTarget] {
        oppenents.flatMap { opponent in
            let name = opponentName(for: opponent)
            let key = opponentKey(for: opponent)
            return (opponent.commander ?? []).map { commander in
                CommanderTarget(
                    id: "\(key)::\(commander)",
                    opponentName: name,
                    commander: commander
                )
            }
        }
    }

    private var commanderGroups: [CommanderGroup] {
        oppenents.compactMap { opponent in
            let name = opponentName(for: opponent)
            let key = opponentKey(for: opponent)
            let targets = (opponent.commander ?? []).map { commander in
                CommanderTarget(
                    id: "\(key)::\(commander)",
                    opponentName: name,
                    commander: commander
                )
            }
            guard !targets.isEmpty else { return nil }
            return CommanderGroup(id: key, name: name, targets: targets)
        }
    }

    private func damageValue(for target: CommanderTarget) -> Int {
        commanderDamageValues[target.id] ?? 0
    }

    private func increaseCommanderDamage(for target: CommanderTarget) {
        commanderDamageValues[target.id] = damageValue(for: target) + 1
    }

    private func decreaseCommanderDamage(for target: CommanderTarget) {
        commanderDamageValues[target.id] = max(0, damageValue(for: target) - 1)
    }
    
    @ViewBuilder
    private func commanderDamageSheet() -> some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                if commanderGroups.isEmpty {
                    ContentUnavailableView("No commanders listed", systemImage: "person.2.slash")
                } else {
                    ScrollView {
                        VStack(spacing: 10) {
                            ForEach(commanderGroups) { group in
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(group.name)
                                        .font(.headline)
                                    ForEach(group.targets) { target in
                                        HStack(spacing: 8) {
                                            Text(target.commander)
                                                .font(.subheadline)
                                            Spacer()
                                            Button {
                                                decreaseCommanderDamage(for: target)
                                            } label: {
                                                Image(systemName: "minus.circle.fill")
                                                    .font(.title3)
                                            }
                                            Text("\(damageValue(for: target))")
                                                .font(.headline)
                                                .monospacedDigit()
                                                .frame(minWidth: 32)
                                            Button {
                                                increaseCommanderDamage(for: target)
                                            } label: {
                                                Image(systemName: "plus.circle.fill")
                                                    .font(.title3)
                                            }
                                        }
                                    }
                                }
                                .padding(10)
                                .background(.regularMaterial)
                                .cornerRadius(10)
                            }
                        }
                    }
                }
            }
            .padding()
            .navigationTitle("Commander Damage")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { showCommanderDamageSheet = false }
                }
            }
        }
    }
    
    var body: some View {
        VStack {
            Text(displayName)
                .font(.headline)
                .padding(.leading, 8)
            Divider()
            HStack {
                Button {
                    showCommanderDamageSheet = true
                } label: {
                    Image(systemName: "crown.fill")
                        .font(.title3)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Commander damage")
                Spacer()
                Button(action: { didChange(max(0, damage - 1)) }) {
                    Image(systemName: "minus.circle")
                        .font(.system(size: 24))
                }
                Text("\(damage)")
                    .font(.title3)
                    .monospacedDigit()
                    .frame(minWidth: 36)
                Button(action: { didChange(damage + 1) }) {
                    Image(systemName: "plus.circle")
                        .font(.system(size: 24))
                }
            }
        }
        .padding(8)
        .border(Color.gray)
        .shadow(radius: 5)
        .padding(2)
        .sheet(isPresented: $showCommanderDamageSheet) {
            commanderDamageSheet()
                .presentationDetents([.medium, .large])
        }
    }
}

#Preview {
    OpponentRowView(entry: Player(id: "1", playerName: "Goblin", email: "", discordUsername: "Goblin#1234", deckName: "", deck: Player.Deck(name: "Gruul", cards: [], commanders: ["Rograkh", "Silas Renn"]), commander: ["Rograkh", "Silas Renn"], points: 0, absent: false, completedAchievements: [], deckList: [], requiresPasswordSetup: false, passwordNeedsReset: false, damageDealt: 0, pointsEarned: 0), didChange: { newDamage in
        print("Damage updated to \(newDamage)")
    }, oppenents: [
        Player(id: "2", playerName: "Elf", email: "", discordUsername: "Elf#5678", deckName: "", deck: Player.Deck(name: "Partners", cards: [], commanders: ["Tymna", "Kraum"]), commander: ["Tymna", "Kraum"], points: 0, absent: false, completedAchievements: [], deckList: [], requiresPasswordSetup: false, passwordNeedsReset: false, damageDealt: 0, pointsEarned: 0),
        Player(id: "3", playerName: "Knight", email: "", discordUsername: "Knight#2468", deckName: "", deck: Player.Deck(name: "Mono White", cards: [], commanders: ["Adeline"]), commander: ["Adeline"], points: 0, absent: false, completedAchievements: [], deckList: [], requiresPasswordSetup: false, passwordNeedsReset: false, damageDealt: 0, pointsEarned: 0)
    ])
}
