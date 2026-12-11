import Foundation

/// The boundary where a payment path would begin.
///
/// Nothing in this app crosses it: there is no payment provider, no order creation and no checkout
/// mutation anywhere in the code. The type exists so that boundary is explicit, reported in words
/// and tested, rather than implied by a greyed-out button.
struct CheckoutHandoff: Equatable, Sendable {
    enum Status: Equatable, Sendable {
        /// No checkout session can be started from this build.
        case notConnected
    }

    let status: Status

    init(status: Status = .notConnected) {
        self.status = status
    }

    /// Whether the bag can hand anything to a payment path. It cannot, yet.
    var isConnected: Bool {
        switch status {
        case .notConnected:
            return false
        }
    }

    var buttonTitle: String { "Checkout" }

    /// What the bag tells the shopper instead of pretending to take payment.
    var message: String {
        switch status {
        case .notConnected:
            return "Checkout is not connected yet. This build stops where a payment path would begin: no payment provider, no order and no checkout session."
        }
    }

    /// Asking to start a handoff reports the same status. It cannot create anything.
    func start() -> Status { status }
}
