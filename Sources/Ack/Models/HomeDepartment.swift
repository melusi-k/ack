import Foundation

/// One tile of the home screen's department grid: the department's name and the store collection it
/// opens. The tile's picture is that collection's own image, read from the store when the grid
/// appears, so every tile is real store photography rather than artwork the app invents.
struct HomeDepartment: Identifiable, Hashable, Sendable {
    let title: String
    let handle: String

    var id: String { handle }
}

/// The department grid, in the reference app's order.
///
/// Nine of the reference's ten tiles. Financial Services is the tenth, and the store keeps it on a
/// page rather than a collection, so it has no tile here: a tile that cannot open anything is the
/// defect this list avoids.
enum HomeDepartments {
    /// The grid's column count. Five is the reference's, and it fits a phone at 393 points with the
    /// screen's own margins.
    static let columns = 5

    static let tiles: [HomeDepartment] = [
        HomeDepartment(title: "Women", handle: "women"),
        HomeDepartment(title: "Baby", handle: "shop-all-baby"),
        HomeDepartment(title: "Kids", handle: "kids"),
        HomeDepartment(title: "Connect", handle: "connect"),
        HomeDepartment(title: "Men", handle: "mens"),
        HomeDepartment(title: "Beauty", handle: "beauty"),
        HomeDepartment(title: "Homeware", handle: "homeware"),
        HomeDepartment(title: "CUBE", handle: "teens"),
        HomeDepartment(title: "School", handle: "kids-school")
    ]
}
