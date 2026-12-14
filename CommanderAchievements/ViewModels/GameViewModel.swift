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

    // Shared helper to fetch achievements from the API and ensure local Swift Data is in sync.
    // Set randomizeSelection to true when you want a different three-achievement game set.
    public func fetchAndReplaceAchievements(using modelContext: ModelContext, randomizeSelection: Bool = false) async throws {
        // Fetch latest achievements from the API
        let fetched = try await APIService.shared.fetchAchievements()

        // Ensure local Swift Data is synced (inserts completed achievement entities as needed)
        try await APIService.shared.syncAchievementsToSwiftData(using: modelContext)

        if randomizeSelection {
            self.achievements = pickRandomGameAchievements(from: fetched)
        } else {
            // Keep a stable set of the first three achievements for regular loads.
            self.achievements = Array(fetched.prefix(3))
        }
    }
}
