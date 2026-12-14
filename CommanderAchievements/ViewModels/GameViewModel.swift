//
//  GameViewModel.swift
//  CommanderAchievements
//
//  Created by jason debottis on 9/14/26.
//

import Combine
import SwiftData

class GameViewModel: ObservableObject {
    @Published var players: [Player]
    @Published var achievements: [Achievement] = []

    init(players: [Player] = []) {
        self.players = players
    }

    private func pickRandomGameAchievements(from fetched: [Achievement], count: Int = 3) -> [Achievement] {
        Array(fetched.shuffled().prefix(count))
    }

    // Shared helper to fetch achievements from the API and optionally sync local SwiftData.
    public func fetchAndReplaceAchievements(using context: ModelContext? = nil, randomizeSelection: Bool = false) async throws {
        let fetched = try await APIService.shared.fetchAchievements()
        let nextAchievements = randomizeSelection ? pickRandomGameAchievements(from: fetched) : fetched
        await MainActor.run {
            self.achievements = nextAchievements
        }

        if let context {
            try await APIService.shared.syncAchievementsToSwiftData(using: context)
        }
    }

    // Explicit entry point for new games so callers always get a three-achievement set.
    public func fetchRandomGameAchievements(using context: ModelContext? = nil) async throws {
        let fetched = try await APIService.shared.fetchAchievements()
        let randomized = pickRandomGameAchievements(from: fetched, count: 3)
        await MainActor.run {
            self.achievements = randomized
        }

        if let context {
            try await APIService.shared.syncAchievementsToSwiftData(using: context)
        }
    }
}
