import Foundation

/// Where the bag is kept between launches.
///
/// The bag is the one part of the shop a shopper expects to survive closing the app: they put it
/// there on purpose. It lives on this phone and nowhere else, because there is no account to hang a
/// server-side cart on, and nothing in this build talks to a checkout session.
/// Not `Sendable`: the shop reads and writes it from the main actor only, and `UserDefaults` is not
/// a value type that can be handed across actors safely.
protocol BagStorage {
    func load() -> [BagLine]
    func save(_ lines: [BagLine])
}

/// A bag that does not outlive the app run. The default, so anything that builds a shop without
/// saying where its bag lives keeps the bag in memory: tests are the main caller, and one test's bag
/// must never come back in the next one. The app itself passes `PhoneBagStorage`.
struct TransientBagStorage: BagStorage {
    func load() -> [BagLine] { [] }
    func save(_ lines: [BagLine]) {}
}

/// The bag kept in this app's own storage, under a key that carries the saved shape's version so a
/// change to what a line holds cannot be read as a bag written by an older build.
struct PhoneBagStorage: BagStorage {
    let defaults: UserDefaults
    let key: String

    init(defaults: UserDefaults = .standard, key: String = "bag-lines-v1") {
        self.defaults = defaults
        self.key = key
    }

    func load() -> [BagLine] {
        guard let data = defaults.data(forKey: key) else { return [] }
        // A bag that cannot be read is an empty bag, not a crash: the shopper loses a saved bag, not
        // the app.
        return (try? JSONDecoder().decode([BagLine].self, from: data)) ?? []
    }

    func save(_ lines: [BagLine]) {
        guard lines.isEmpty == false else {
            defaults.removeObject(forKey: key)
            return
        }
        guard let data = try? JSONEncoder().encode(lines) else { return }
        defaults.set(data, forKey: key)
    }
}
