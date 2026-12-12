import Foundation

/// The boundary where the store's own checkout begins.
///
/// The app hands the bag to Shopify and nothing more: no payment provider of its own, no order
/// creation, no card data. When the bag can be addressed as a cart permalink the handoff is ready
/// and carries that URL; when it cannot, it says so instead of opening a broken sheet.
struct CheckoutHandoff: Equatable, Sendable {
    enum Status: Equatable, Sendable {
        /// The bag cannot be turned into a checkout link, or there is nothing in it.
        case notConnected
        /// A checkout the store will open, at this URL.
        case ready(URL)
    }

    let status: Status

    init(status: Status = .notConnected) {
        self.status = status
    }

    init(url: URL?) {
        if let url {
            self.status = .ready(url)
        } else {
            self.status = .notConnected
        }
    }

    /// The checkout the store will open, when the bag can be handed over.
    var checkoutURL: URL? {
        if case let .ready(url) = status { return url }
        return nil
    }

    /// Whether the bag can hand anything to the store's checkout.
    var isConnected: Bool { checkoutURL != nil }

    var buttonTitle: String { "Checkout" }

    /// What the bag tells the shopper. Signing in happens inside the store's checkout, so the copy
    /// says that rather than promising a guest path the store has turned off.
    var message: String {
        switch status {
        case .ready:
            return "You will sign in inside the store's checkout. Payment is handled by Ackermans, not in this app."
        case .notConnected:
            return "Checkout cannot be started yet: the bag could not be turned into a store checkout link."
        }
    }

    /// Asking to start a handoff reports what it can do. It creates nothing by itself.
    func start() -> Status { status }
}
