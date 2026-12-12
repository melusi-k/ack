import Foundation

/// One block of the home screen, as the app renders it.
///
/// A block never carries a price. The store's banners do name prices, and a captured price goes
/// stale the moment it ships, so a heading is words only; a price belongs to a product, and
/// products come from the store.
struct HomeBlock: Identifiable, Hashable, Sendable, Codable {
    /// The block kinds the app knows how to draw. A kind it does not know is dropped by the
    /// source rather than drawn as a blank space.
    enum Kind: String, CaseIterable, Sendable, Codable {
        case hero
        case promo
        case carousel
        case categoryStrip = "category_strip"

        /// Accepts the spellings a metaobject choice may carry: "category strip", "Category Strip",
        /// "category_strip", "categoryStrip".
        init?(loosely value: String) {
            switch value.lowercased().filter(\.isLetter) {
            case "hero": self = .hero
            case "promo", "promocard", "promotion": self = .promo
            case "carousel", "productcarousel": self = .carousel
            case "categorystrip", "categories", "category": self = .categoryStrip
            default: return nil
            }
        }
    }

    let kind: Kind
    let heading: String
    let imageURL: URL?
    /// The artwork the store shows on a phone, when it has one. The home page's Financial Services
    /// hero ships a 1600 by 86 strip for desktop and a 768 by 138 banner for phones, chosen in the
    /// page by two images with responsive visibility classes rather than by a `<picture>` element.
    /// Nil means the block has one image for every width.
    let mobileImageURL: URL?
    let linkURL: URL?
    /// For a carousel, the collection the products are read from.
    let collectionHandle: String?
    let tiles: [HomeTile]
    let position: Int
    /// Where a captured block was taken from. Nil when the block came from the store.
    let sourceURL: URL?

    var id: String { "\(kind.rawValue)-\(position)" }

    init(
        kind: Kind,
        heading: String,
        imageURL: URL? = nil,
        mobileImageURL: URL? = nil,
        linkURL: URL? = nil,
        collectionHandle: String? = nil,
        tiles: [HomeTile] = [],
        position: Int,
        sourceURL: URL? = nil
    ) {
        self.kind = kind
        self.heading = heading
        self.imageURL = imageURL
        self.mobileImageURL = mobileImageURL
        self.linkURL = linkURL
        self.collectionHandle = collectionHandle
        self.tiles = tiles
        self.position = position
        self.sourceURL = sourceURL
    }

    /// A captured block only carries what that block needs: a carousel has no tiles, a hero has
    /// no collection. Missing keys are empty, not an error.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        kind = try container.decode(Kind.self, forKey: .kind)
        heading = try container.decode(String.self, forKey: .heading)
        imageURL = try container.decodeIfPresent(URL.self, forKey: .imageURL)
        mobileImageURL = try container.decodeIfPresent(URL.self, forKey: .mobileImageURL)
        linkURL = try container.decodeIfPresent(URL.self, forKey: .linkURL)
        collectionHandle = try container.decodeIfPresent(String.self, forKey: .collectionHandle)
        tiles = try container.decodeIfPresent([HomeTile].self, forKey: .tiles) ?? []
        position = try container.decode(Int.self, forKey: .position)
        sourceURL = try container.decodeIfPresent(URL.self, forKey: .sourceURL)
    }
}

/// One tile of a category strip: a collection and the artwork the shop shows for it.
struct HomeTile: Identifiable, Hashable, Sendable, Codable {
    let title: String
    let collectionHandle: String
    let imageURL: URL?

    var id: String { collectionHandle }

    init(title: String, collectionHandle: String, imageURL: URL? = nil) {
        self.title = title
        self.collectionHandle = collectionHandle
        self.imageURL = imageURL
    }
}
