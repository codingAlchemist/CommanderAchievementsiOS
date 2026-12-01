import Foundation
import Combine

final class GameSessionManager: ObservableObject {
    enum Mode {
        case idle
        case hosting
        case browsing
    }

    struct DiscoveredHost: Identifiable, Hashable {
        let id: String
        let name: String
        let deviceType: String
    }

    @Published private(set) var connectedPlayerNames: [String] = []
    @Published private(set) var availableHostNames: [String] = []
    @Published private(set) var availableHosts: [DiscoveredHost] = []
    @Published private(set) var mode: Mode = .idle

    private let localPlayerName: String

    init(localPlayerName: String) {
        let safeName = localPlayerName.trimmingCharacters(in: .whitespacesAndNewlines)
        self.localPlayerName = safeName.isEmpty ? "Commander Player" : safeName
    }

    func startHosting() {
        mode = .hosting
        connectedPlayerNames = [localPlayerName]
    }

    func stopHosting() {
        if mode == .hosting {
            mode = .idle
        }
        connectedPlayerNames = []
    }

    func startBrowsing() {
        mode = .browsing
        availableHostNames = []
        availableHosts = []
        connectedPlayerNames = []
    }

    func stopBrowsing() {
        if mode == .browsing {
            mode = .idle
        }
        availableHostNames = []
        availableHosts = []
        connectedPlayerNames = []
    }

    func inviteHost(named hostName: String) {
        guard mode == .browsing else { return }
        connectedPlayerNames = [localPlayerName, hostName]
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    func disconnect() {
        stopHosting()
        stopBrowsing()
    }
}
