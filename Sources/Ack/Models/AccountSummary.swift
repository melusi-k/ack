import Foundation

/// The account-backed rows the reference app has inside Account.
///
/// Each one needs the customer account sign-in this app does not have yet, so each row says what it
/// would show and why it is empty. None of them is a link: a row that opens nothing is worse than a
/// row that says plainly why it cannot open.
enum AccountSummaryRow: String, CaseIterable, Identifiable, Sendable {
    case orders
    case addresses
    case paymentMethods

    var id: String { rawValue }

    var title: String {
        switch self {
        case .orders: "Orders"
        case .addresses: "Addresses"
        case .paymentMethods: "Payment methods"
        }
    }

    var symbol: String {
        switch self {
        case .orders: "shippingbox"
        case .addresses: "mappin.and.ellipse"
        case .paymentMethods: "creditcard"
        }
    }

    /// What the row shows now: why it is empty, in the shopper's words.
    var status: String {
        switch self {
        case .orders: "Sign in to see your orders"
        case .addresses: "Sign in to see your delivery addresses"
        case .paymentMethods: "Sign in to see your saved cards"
        }
    }
}
