import Foundation
import SwiftData

@Model
final class CompletedAchievementEntity {
    var id: String
    var playerID: String
    @Attribute(.unique) var completionID: String
    var title: String
    var achievementDescription: String
    var rarity: String
    var category: String
    var reward: String
    var points: Int
    var completedAt: Date

    init(
        id: String,
        playerID: String = "",
        title: String = "",
        achievementDescription: String = "",
        rarity: String = "",
        category: String = "",
        reward: String = "",
        points: Int = 0,
        completedAt: Date = Date()
    ) {
        self.id = id
        self.playerID = playerID
        self.completionID = Self.makeCompletionID(achievementID: id, playerID: playerID)
        self.title = title
        self.achievementDescription = achievementDescription
        self.rarity = rarity
        self.category = category
        self.reward = reward
        self.points = points
        self.completedAt = completedAt
    }

    static func makeCompletionID(achievementID: String, playerID: String) -> String {
        "\(achievementID)|\(playerID)"
    }
}
