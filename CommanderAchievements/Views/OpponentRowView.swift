import SwiftUI

struct OpponentRowView: View {
    let entry: Player
    var displayName: String { (entry.playerName?.isEmpty ?? true) ? "Unnamed Player" : (entry.playerName ?? "Unnamed Player") }
    var earnedPoints: Int { entry.pointsEarned ?? 0 }

    var body: some View {
        VStack {
            HStack(spacing: 8) {
                Text(displayName)
                    .font(.headline)
                Text("\(earnedPoints) pts")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.leading, 8)
        }
        .padding(8)
        .border(Color.gray)
        .shadow(radius: 5)
        .padding(2)
    }
}

#Preview {
    OpponentRowView(entry: Player(id: "1", playerName: "Goblin", email: "", discordUsername: "Goblin#1234", deckName: "", deck: Player.Deck(name: "Gruul", cards: [], commanders: ["Rograkh", "Silas Renn"]), commander: "Rograkh, Silas Renn", points: 0, absent: false, completedAchievements: [], deckList: [], requiresPasswordSetup: false, passwordNeedsReset: false, damageDealt: 0, pointsEarned: 0))
}
