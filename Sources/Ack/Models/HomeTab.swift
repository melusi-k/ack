import Foundation

/// One tab of the home screen's pill row.
///
/// The reference app carries five pills: Home, For You, Flash Sale, A+ Sign Up and Shop Edit. This
/// app ships the ones that lead somewhere real. Home is the feed the row sits on. For You opens the
/// app's own screen for the rows the feed already carries. Flash Sale, New Arrivals and Shop Edit
/// open the store's own collections in the catalogue. A+ Sign Up needs a native sign-up flow before
/// it can have a pill: a pill that opens a web view, or opens nothing at all, is worse than a pill
/// that is not there.
enum HomeTab: String, CaseIterable, Identifiable, Hashable {
    case home
    case forYou
    case flashSale
    case newArrivals
    case shopEdit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: "Home"
        case .forYou: "For You"
        case .flashSale: "Flash Sale"
        // The store's own title for the collection, not a name invented here.
        case .newArrivals: "New Arrivals"
        case .shopEdit: "Shop Edit"
        }
    }

    /// Where a pill leads. Home is the screen the row sits on, For You is the app's own screen, and
    /// the rest are store collections opened in the catalogue.
    enum Destination: Hashable {
        case none
        case forYou
        case collection(String)
    }

    var destination: Destination {
        switch self {
        case .home: .none
        case .forYou: .forYou
        case .flashSale: .collection("sale")
        case .newArrivals: .collection("new-arrivals")
        case .shopEdit: .collection("the-resort-shop")
        }
    }

    /// The store collection the pill opens, or nil when the pill opens something that is not a
    /// collection: the screen itself, or the app's own For You screen.
    var collectionHandle: String? {
        if case .collection(let handle) = destination {
            return handle
        }
        return nil
    }

    /// True for the pill the shopper is already on.
    var isSelected: Bool { destination == .none }
}

/// A screen inside the Shop tab's stack that is the app's own rather than a store collection.
enum HomeRoute: Hashable {
    /// The For You screen: the rows the home feed carries, given the destination the reference gives
    /// them.
    case forYou
}
