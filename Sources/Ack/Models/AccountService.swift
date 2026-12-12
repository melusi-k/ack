import Foundation

/// The store's own service pages, as data: what the row says, and the page it opens.
///
/// The app does not rebuild delivery terms, returns policy, the store list or the contact form. It
/// opens the store's own page for each, inside the app, and says on the row that this is the store's
/// website rather than an app screen, so nobody mistakes a web page for something the app built.
struct AccountService: Identifiable, Hashable, Sendable {
    let title: String
    /// The line under the title: what the page answers, and that it is the store's site.
    let detail: String
    /// The store's page. A path, resolved against the store's domain, so a test can check every one
    /// of them is a real address on the store and not a guess.
    let path: String

    var id: String { title }

    static let storeDomain = "www.ackermans.co.za"

    /// The page's address, or nil when the path cannot be read as a URL.
    var url: URL? {
        URL(string: "https://\(Self.storeDomain)\(path)")
    }

    /// The four pages the Account tab carries. Each was opened on 12 December 2026 and answered 200;
    /// the store's footer links to the same paths.
    static let all: [AccountService] = [
        AccountService(
            title: "Delivery",
            detail: "Delivery options, charges and how long an order takes, on the store's website.",
            path: "/pages/delivery-options"
        ),
        AccountService(
            title: "Returns",
            detail: "Returns and exchanges, in store and online, on the store's website.",
            path: "/pages/returns-refunds"
        ),
        AccountService(
            title: "Store locator",
            detail: "Every Ackermans store, with trading hours, on the store's website.",
            path: "/pages/store-directory"
        ),
        AccountService(
            title: "Contact us",
            detail: "The store's contact details and help pages, on the store's website.",
            path: "/pages/contact"
        )
    ]
}
