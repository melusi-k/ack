import Observation

/// Which tab is on screen, for a screen that needs to send the shopper to a different one.
///
/// The product page offers the bag once something is in it, and a shopper should not have to know
/// which tab their bag lives on to find what they just added. The tab selection belongs to the app,
/// so the app hands this the way to move it and every screen asks through that one door.
@MainActor
@Observable
final class TabRouting {
    private var open: ((ShopTab) -> Void)?

    /// Told once by the app that owns the tab selection.
    func connect(_ open: @escaping (ShopTab) -> Void) {
        self.open = open
    }

    /// Moves to a tab, when the app has said how.
    func show(_ tab: ShopTab) {
        open?(tab)
    }
}
