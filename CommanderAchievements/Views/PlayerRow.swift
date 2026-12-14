import SwiftUI

struct PlayerRow: View {
    let entry: Player
    var displayName: String { (entry.playerName?.isEmpty ?? true) ? "Unnamed Player" : (entry.playerName ?? "Unnamed Player") }
    var earnedPoints: Int { entry.pointsEarned ?? 0 }

    // Keeps player accent color stable for the current id.
    private var accentColor: Color {
        let sourceID = (entry.id?.isEmpty == false) ? entry.id! : displayName
        let hash = UInt(bitPattern: sourceID.hashValue)
        let hue = Double(hash % 360) / 360.0
        return Color(hue: hue, saturation: 0.62, brightness: 0.95)
    }

    var body: some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2)
                .fill(accentColor)
                .frame(width: 6)

            Image(systemName: "person.fill")
                .foregroundStyle(.secondary)

            Text(displayName)
                .font(.headline)
                .foregroundStyle(.primary)

            Spacer()

            Text("\(earnedPoints) pts")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(.regularMaterial)
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(accentColor.opacity(0.65), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.18), radius: 3, x: 0, y: 1)
    }
}

#Preview {
    PlayerRow(entry: Player(id: "1", playerName: "Goblin", email: "", discordUsername: "Goblin#1234", deckName: "", deck: Player.Deck(name: "Gruul", cards: [], commanders: ["Rograkh", "Silas Renn"]), commander: "Rograkh, Silas Renn", points: 0, absent: false, completedAchievements: [], deckList: [], requiresPasswordSetup: false, passwordNeedsReset: false, damageDealt: 0, pointsEarned: 0))
}
