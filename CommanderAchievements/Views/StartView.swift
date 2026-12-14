//
//  StartView.swift
//  CommanderAchievements
//
//  Created by Jason DeBottis on 12/13/26.
//
import SwiftUI
import SwiftData

struct StartView: View {
    @State private var navigateToGame = false
    @StateObject private var gameViewModel = GameViewModel()
    @Environment(\.modelContext) private var modelContext: ModelContext
    @Query(sort: \AchievementEntity.title) private var savedAchievementEntities: [AchievementEntity]
    @State private var didAnimateIntro = false
    @State private var isReplacingSavedAchievements = false

    private var hasSavedAchievements: Bool {
        !savedAchievementEntities.isEmpty
    }

    private func replaceSavedAchievements() {
        Task {
            isReplacingSavedAchievements = true
            defer { isReplacingSavedAchievements = false }
            do {
                try await gameViewModel.fetchAndReplaceAchievements(using: modelContext)
            } catch {
                print("Failed to replace saved achievements: \(error)")
            }
        }
    }

    private func startGame() {
        Task {
            if !hasSavedAchievements {
                try? await gameViewModel.fetchAndReplaceAchievements(using: modelContext)
            }
            navigateToGame = true
        }
    }

    var body: some View {
        VStack(alignment: .center, spacing: 12) {
            Text("Commander Achievements")
                .font(.system(size: 40, weight: .bold))
                .padding(.bottom, 20)
                .opacity(didAnimateIntro ? 1 : 0)
                .offset(y: didAnimateIntro ? 0 : 10)

            Button(action: startGame) {
                Label("Start Game", systemImage: "play.fill")
                    .font(.title3.weight(.semibold))
            }
            .buttonStyle(StartGamePrimaryButtonStyle())
            .opacity(didAnimateIntro ? 1 : 0)

            if hasSavedAchievements {
                Button(action: replaceSavedAchievements) {
                    Label(isReplacingSavedAchievements ? "Replacing..." : "Replace Saved Achievements", systemImage: "arrow.triangle.2.circlepath")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .disabled(isReplacingSavedAchievements)
                .opacity(didAnimateIntro ? 1 : 0)
            }
        }
        .padding(.horizontal, 24)
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                didAnimateIntro = true
            }
        }
        .navigationDestination(isPresented: $navigateToGame) {
            GameCreationView()
        }
    }
}

#Preview {
    NavigationStack {
        StartView()
    }
    .modelContainer(for: [AchievementEntity.self, CompletedAchievementEntity.self], inMemory: true)
}
