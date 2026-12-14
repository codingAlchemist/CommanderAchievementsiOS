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
    @State private var navigateToGame = false
    @State private var editingPlayerIndex: Int?
    @State private var editedPlayerName: String = ""
    @State private var showingEditPlayerAlert = false
    @FocusState private var isPlayerNameInputFocused: Bool

    private var canAddPlayer: Bool {
        let trimmedName = playerNameInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return false }
        guard players.count < playerCount else { return false }
        return !players.contains { $0.caseInsensitiveCompare(trimmedName) == .orderedSame }
    }

    private var canStartGame: Bool {
        players.count == playerCount
    }

    private var canSaveEditedPlayer: Bool {
        guard let editingPlayerIndex else { return false }
        let trimmedName = editedPlayerName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return false }

        return !players.enumerated().contains { index, existingName in
            index != editingPlayerIndex && existingName.caseInsensitiveCompare(trimmedName) == .orderedSame
        }
    }

    private func addPlayer() {
        let trimmedName = playerNameInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canAddPlayer, !trimmedName.isEmpty else { return }
        players.append(trimmedName)
        playerNameInput = ""
        isPlayerNameInputFocused = true
    }

    private func beginEditingPlayer(at index: Int) {
        guard players.indices.contains(index) else { return }
        editingPlayerIndex = index
        editedPlayerName = players[index]
        showingEditPlayerAlert = true
    }

    private func saveEditedPlayer() {
        guard canSaveEditedPlayer, let editingPlayerIndex, players.indices.contains(editingPlayerIndex) else { return }
        players[editingPlayerIndex] = editedPlayerName.trimmingCharacters(in: .whitespacesAndNewlines)
        resetEditingState()
    }

    private func removePlayer(at index: Int) {
        guard players.indices.contains(index) else { return }
        players.remove(at: index)
    }

    private func resetEditingState() {
        editingPlayerIndex = nil
        editedPlayerName = ""
        showingEditPlayerAlert = false
    }

    var body: some View {
        Form {
            Section("Game Setup") {
                Stepper(value: $playerCount, in: 2...6) {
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
                    binding: $playerNameInput,
                    focus: $isPlayerNameInputFocused
                )
                .submitLabel(.done)
                .onSubmit {
                    addPlayer()
                }
                .listRowBackground(Color.blue.opacity(0.7))

                Button("Add Player") {
                    addPlayer()
                }
                .disabled(!canAddPlayer)

                Button {
                    navigateToGame = true
                } label: {
                    Label("Start Game", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canStartGame)

                if players.isEmpty {
                    Text("Add player names to build your game roster.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(players.enumerated()), id: \.offset) { index, player in
                        HStack {
                            Label(player, systemImage: "person")
                            Spacer()
                            Button("Edit") {
                                beginEditingPlayer(at: index)
                            }
                            .buttonStyle(.borderless)

                            Button {
                                removePlayer(at: index)
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                            .foregroundStyle(.red)
                            .accessibilityLabel("Remove \(player)")
                        }
                    }
                }
            }
        }
        .navigationTitle("Create Game")
        .navigationDestination(isPresented: $navigateToGame) {
            GameView(initialPlayerNames: players)
        }
        .onChange(of: playerCount) { _, newValue in
            if players.count > newValue {
                players = Array(players.prefix(newValue))
            }
        }
        .onAppear {
            isPlayerNameInputFocused = true
        }
        .alert("Edit Player", isPresented: $showingEditPlayerAlert) {
            TextField("Player Name", text: $editedPlayerName)
            Button("Cancel", role: .cancel) {
                resetEditingState()
            }
            Button("Save") {
                saveEditedPlayer()
            }
            .disabled(!canSaveEditedPlayer)
        } message: {
            Text("Update the player's name.")
        }
    }
}

#Preview {
    GameCreationView()
}
