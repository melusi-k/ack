import Foundation

/// One tab of the home screen's pill row.
///
/// The reference app carries five pills: Home, For You, Flash Sale, A+ Sign Up and Shop Edit. This
/// app ships only the ones that lead somewhere real. Home is the feed the row sits on. Flash Sale,
/// New Arrivals and Shop Edit open the store's own collections in the catalogue. For You arrives with its own
/// slice, and A+ Sign Up needs a native sign-up flow before it can have a pill: a pill that opens a
/// web view, or opens nothing at all, is worse than a pill that is not there.
enum HomeTab: String, CaseIterable, Identifiable, Hashable {
    case home
    case flashSale
    case newArrivals
    case shopEdit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: "Home"
        case .flashSale: "Flash Sale"
        // The store's own title for the collection, not a name invented here.
        case .newArrivals: "New Arrivals"
        case .shopEdit: "Shop Edit"
        }
    }

    /// The store collection the pill opens. Home is the screen itself, so it opens nothing and is
    /// drawn as the selected pill.
    var collectionHandle: String? {
        switch self {
        case .home: nil
        case .flashSale: "sale"
        case .newArrivals: "new-arrivals"
        case .shopEdit: "the-resort-shop"
        }
    }

    /// True for the pill the shopper is already on.
    var isSelected: Bool { collectionHandle == nil }
}
