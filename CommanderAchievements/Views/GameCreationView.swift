//
//  GameCreationView.swift
//  CommanderAchievements
//
//  Created by Jason DeBottis on 11/30/26.
//
import SwiftUI

struct GameCreationView: View {
    @State private var playerCount: Int = 4
    @State private var playerNameInput: String = ""
    @State private var players: [String] = []

    private var canAddPlayer: Bool {
        let trimmedName = playerNameInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return false }
        guard players.count < playerCount else { return false }
        return !players.contains { $0.caseInsensitiveCompare(trimmedName) == .orderedSame }
    }

    private func addPlayer() {
        let trimmedName = playerNameInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canAddPlayer, !trimmedName.isEmpty else { return }
        players.append(trimmedName)
        playerNameInput = ""
    }

    var body: some View {
        Form {
            Section("Game Setup") {
                Stepper(value: $playerCount, in: 2...8) {
                    HStack {
                        Text("Players")
                        Spacer()
                        Text("\(playerCount)")
                            .foregroundStyle(.secondary)
                    }
                }

                Picker("Quick Select", selection: $playerCount) {
                    ForEach(2...6, id: \.self) { count in
                        Text("\(count)").tag(count)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Players (\(players.count)/\(playerCount))") {
                FormField(
                    label: "Player Name",
                    systemImage: "person.fill",
                    binding: $playerNameInput
                )
                .listRowBackground(Color.blue.opacity(0.7))

                Button("Add Player") {
                    addPlayer()
                }
                .disabled(!canAddPlayer)

                if players.isEmpty {
                    Text("Add player names to build your game roster.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(players, id: \.self) { player in
                        Label(player, systemImage: "person")
                    }
                    .onDelete { indexSet in
                        players.remove(atOffsets: indexSet)
                    }
                }
            }
        }
        .navigationTitle("Create Game")
        .onChange(of: playerCount) { _, newValue in
            if players.count > newValue {
                players = Array(players.prefix(newValue))
            }
        }
    }
}

#Preview {
    GameCreationView()
}
