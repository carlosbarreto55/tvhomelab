import Foundation

struct TVSettings: Equatable {
    static let defaultHost = "192.168.1.6"

    var host: String
    /// Needed to turn the TV on, when it cannot be asked for it.
    var mac: String?
    var name: String
    var model: String
    var token: String?
}

/// The TV's address and identity in preferences and its pairing token in
/// the Keychain. The token never goes into preferences.
struct TVSettingsStore {
    private enum Key {
        static let host = "tv.host"
        static let mac = "tv.mac"
        static let name = "tv.name"
        static let model = "tv.model"
        static let keepsOnTop = "window.keepsOnTop"
    }

    var defaults: UserDefaults = .standard
    var keychain = KeychainStore()

    /// The saved TV, or `nil` before the first pairing.
    func load() -> TVSettings? {
        guard let host = defaults.string(forKey: Key.host) else { return nil }
        return TVSettings(
            host: host,
            mac: defaults.string(forKey: Key.mac),
            name: defaults.string(forKey: Key.name) ?? "TV",
            model: defaults.string(forKey: Key.model) ?? "",
            token: (try? keychain.read()) ?? nil
        )
    }

    func save(_ settings: TVSettings) throws {
        if let token = settings.token {
            try keychain.save(token)
        } else {
            try keychain.delete()
        }
        saveIdentity(settings)
    }

    /// Saves everything but the token.
    func saveIdentity(_ settings: TVSettings) {
        defaults.set(settings.host, forKey: Key.host)
        defaults.set(settings.mac, forKey: Key.mac)
        defaults.set(settings.name, forKey: Key.name)
        defaults.set(settings.model, forKey: Key.model)
    }

    func saveToken(_ token: String) throws {
        try keychain.save(token)
    }

    /// Removes the token and the saved TV.
    func forget() throws {
        try keychain.delete()
        for key in [Key.host, Key.mac, Key.name, Key.model] {
            defaults.removeObject(forKey: key)
        }
    }

    var keepsOnTop: Bool {
        get { defaults.bool(forKey: Key.keepsOnTop) }
        nonmutating set { defaults.set(newValue, forKey: Key.keepsOnTop) }
    }
}
