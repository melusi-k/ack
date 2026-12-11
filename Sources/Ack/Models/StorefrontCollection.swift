import Foundation

/// A collection as the store describes it. `handle` is what the Storefront API is queried by, and
/// `title` is the store's own wording rather than one the app invents.
struct StorefrontCollection: Identifiable, Hashable, Sendable {
    let id: String
    let handle: String
    let title: String
    let descriptionText: String
    let imageURL: URL?

    init(id: String, handle: String, title: String, descriptionText: String = "", imageURL: URL? = nil) {
        self.id = id
        self.handle = handle
        self.title = title
        self.descriptionText = descriptionText
        self.imageURL = imageURL
    }

    /// What the app can show before the store answers, or when no store is connected.
    static let builtIn: [StorefrontCollection] = ProductCollection.browsable.map { collection in
        StorefrontCollection(id: collection.rawValue, handle: collection.rawValue, title: collection.title)
    }
}
