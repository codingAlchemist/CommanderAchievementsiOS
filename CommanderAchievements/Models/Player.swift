//
//  Player.swift
//  CommanderAchievements
//
//  Created by jason debottis on 8/13/26.
//
import Foundation

public struct Player: Codable, Sendable, Identifiable {
    public struct Deck: Codable, Sendable {
        public let name: String?
        public let cards: [String]?
        public let commanders: [String]?

        public init(name: String? = nil, cards: [String]? = nil, commanders: [String]? = nil) {
            self.name = name
            self.cards = cards
            self.commanders = commanders
        }
    }

    public var id: String?
    public var playerName: String?
    public var email: String?
    public var discordUsername: String?
    public var deckName: String? = nil
    public var deck: Deck? = nil
    public var commander: String?
    public var points: Int?
    public var absent: Bool?
    public var completedAchievements: [String]?
    public var deckList: [String]?
    public var requiresPasswordSetup: Bool?
    public var passwordNeedsReset: Bool?
    public var damageDealt: Int?
    public var pointsEarned: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case playerName
        case email
        case discordUsername
        case deckName
        case deck
        case commander
        case points
        case absent
        case completedAchievements
        case deckList
        case requiresPasswordSetup
        case passwordNeedsReset
        case damageDealt
        case pointsEarned
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(String.self, forKey: .id)
        self.playerName = try container.decodeIfPresent(String.self, forKey: .playerName)
        self.email = try container.decodeIfPresent(String.self, forKey: .email)
        self.discordUsername = try container.decodeIfPresent(String.self, forKey: .discordUsername)
        self.deckName = try container.decodeIfPresent(String.self, forKey: .deckName)
        self.deck = try container.decodeIfPresent(Deck.self, forKey: .deck)

        // Accept either "Commander A" or ["Commander A", "Commander B"] and normalize to a string.
        if let singleCommander = try container.decodeIfPresent(String.self, forKey: .commander) {
            self.commander = singleCommander
        } else if let commanders = try container.decodeIfPresent([String].self, forKey: .commander) {
            self.commander = commanders.joined(separator: ", ")
        } else {
            self.commander = nil
        }

        self.points = try container.decodeIfPresent(Int.self, forKey: .points)
        self.absent = try container.decodeIfPresent(Bool.self, forKey: .absent)
        self.completedAchievements = try container.decodeIfPresent([String].self, forKey: .completedAchievements)
        self.deckList = try container.decodeIfPresent([String].self, forKey: .deckList)
        self.requiresPasswordSetup = try container.decodeIfPresent(Bool.self, forKey: .requiresPasswordSetup)
        self.passwordNeedsReset = try container.decodeIfPresent(Bool.self, forKey: .passwordNeedsReset)
        self.damageDealt = try container.decodeIfPresent(Int.self, forKey: .damageDealt)
        self.pointsEarned = try container.decodeIfPresent(Int.self, forKey: .pointsEarned)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(self.id, forKey: .id)
        try container.encodeIfPresent(self.playerName, forKey: .playerName)
        try container.encodeIfPresent(self.email, forKey: .email)
        try container.encodeIfPresent(self.discordUsername, forKey: .discordUsername)
        try container.encodeIfPresent(self.deckName, forKey: .deckName)
        try container.encodeIfPresent(self.deck, forKey: .deck)
        try container.encodeIfPresent(self.commander, forKey: .commander)
        try container.encodeIfPresent(self.points, forKey: .points)
        try container.encodeIfPresent(self.absent, forKey: .absent)
        try container.encodeIfPresent(self.completedAchievements, forKey: .completedAchievements)
        try container.encodeIfPresent(self.deckList, forKey: .deckList)
        try container.encodeIfPresent(self.requiresPasswordSetup, forKey: .requiresPasswordSetup)
        try container.encodeIfPresent(self.passwordNeedsReset, forKey: .passwordNeedsReset)
        try container.encodeIfPresent(self.damageDealt, forKey: .damageDealt)
        try container.encodeIfPresent(self.pointsEarned, forKey: .pointsEarned)
    }

    public init(
        id: String? = nil,
        playerName: String? = nil,
        email: String? = nil,
        discordUsername: String? = nil,
        deckName: String? = nil,
        deck: Deck? = nil,
        commander: String? = nil,
        points: Int? = nil,
        absent: Bool? = nil,
        completedAchievements: [String]? = nil,
        deckList: [String]? = nil,
        requiresPasswordSetup: Bool? = nil,
        passwordNeedsReset: Bool? = nil,
        damageDealt: Int? = nil,
        pointsEarned: Int? = nil
    ) {
        self.id = id
        self.playerName = playerName
        self.email = email
        self.discordUsername = discordUsername
        self.deckName = deckName
        self.deck = deck
        self.commander = commander
        self.points = points
        self.absent = absent
        self.completedAchievements = completedAchievements
        self.deckList = deckList
        self.requiresPasswordSetup = requiresPasswordSetup
        self.passwordNeedsReset = passwordNeedsReset
        self.damageDealt = damageDealt
        self.pointsEarned = pointsEarned
    }

    // Convenience initializer for in-game participant rows.
    public init(name: String, damageDealt: Int = 0, pointsEarned: Int = 0) {
        self.init(
            id: UUID().uuidString,
            playerName: name,
            damageDealt: damageDealt,
            pointsEarned: pointsEarned
        )
    }
}
