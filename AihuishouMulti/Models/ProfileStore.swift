import Combine
import Foundation
import WebKit

/// Persists account-space metadata in UserDefaults. The actual browsing data
/// never lives here: WebKit keeps each space in its own persistent data store.
final class ProfileStore: ObservableObject {
    @Published private(set) var profiles: [AccountProfile] = []

    private let defaults: UserDefaults
    private let storageKey = "aihuishoumulti.profiles.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    func profile(id: UUID) -> AccountProfile? {
        profiles.first { $0.id == id }
    }

    func nextSuggestedName() -> String {
        let existingNames = Set(profiles.map(\.name))
        var number = profiles.count + 1
        while existingNames.contains("账号 \(number)") {
            number += 1
        }
        return "账号 \(number)"
    }

    @discardableResult
    func addProfile(name: String, startURL: URL, tint: ProfileTint) -> AccountProfile {
        let cleanedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let profile = AccountProfile(
            name: cleanedName.isEmpty ? nextSuggestedName() : cleanedName,
            startURL: startURL,
            tint: tint
        )
        profiles.append(profile)
        save()
        return profile
    }

    func update(_ profile: AccountProfile) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        var cleaned = profile
        let trimmedName = cleaned.name.trimmingCharacters(in: .whitespacesAndNewlines)
        cleaned.name = trimmedName.isEmpty ? profiles[index].name : trimmedName

        // Editing names, colours or home pages must never alter the identity
        // that binds this space to its WebKit data store.
        cleaned.createdAt = profiles[index].createdAt
        cleaned.lastOpenedAt = profiles[index].lastOpenedAt
        profiles[index] = cleaned
        save()
    }

    func markOpened(id: UUID) {
        guard let index = profiles.firstIndex(where: { $0.id == id }) else { return }
        profiles[index].lastOpenedAt = Date()
        save()
    }

    func delete(id: UUID) {
        guard let index = profiles.firstIndex(where: { $0.id == id }) else { return }
        profiles.remove(at: index)
        save()
        clearWebsiteData(for: id)
    }

    /// Removes cookies, local storage, cache and every other WebKit data type
    /// belonging to this space only. If a browser window is still showing the
    /// space, the final container deletion can be refused by WebKit; the
    /// content itself has already been wiped by `removeData`.
    private func clearWebsiteData(for id: UUID) {
        let dataStore = WKWebsiteDataStore(forIdentifier: id)
        dataStore.removeData(
            ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
            modifiedSince: .distantPast
        ) {
            Task {
                try? await WKWebsiteDataStore.remove(forIdentifier: id)
            }
        }
    }

    private func load() {
        guard let data = defaults.data(forKey: storageKey) else { return }
        do {
            profiles = try JSONDecoder().decode([AccountProfile].self, from: data)
        } catch {
            profiles = []
        }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(profiles) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
