import Foundation

/// Where a tap in the shop can land. Routes are values so the screens that push them stay plain
/// views: the home screen pushes, the catalogue and the product page are pushed.
enum ShopRoute: Hashable {
    /// The catalogue, opened on a store collection handle. Nil is the whole shop.
    case catalogue(handle: String?)
    /// The catalogue, opened on one of the curated shops: a rule over the catalogue rather than a
    /// collection the store made.
    case shop(ShopRule)
    /// One product's page.
    case product(Product)
}

extension ShopRoute {
    /// A route for a link the site gave us, when the link points at a collection. A link to anything
    /// else is not ours to open, and the caller keeps its own behaviour for it.
    static func route(for url: URL) -> ShopRoute? {
        guard let handle = collectionHandle(in: url) else { return nil }
        return .catalogue(handle: handle)
    }

    /// The collection handle in a shop URL: `/collections/<handle>` or `/collections/<handle>/...`,
    /// absolute or relative. Query strings and fragments are ignored.
    static func collectionHandle(in url: URL) -> String? {
        let parts = url.path.split(separator: "/").map(String.init)
        guard let index = parts.firstIndex(of: "collections"), parts.count > index + 1 else { return nil }
        let handle = parts[index + 1]
        return handle.isEmpty ? nil : handle
    }
}
