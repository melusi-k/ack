import SwiftUI

/// Where the shop is, so the header, the drawer and the catalogue agree without passing bindings
/// through every view in between.
@Observable
final class ShopNavigationModel {
    /// The Shop tab's stack.
    var path = NavigationPath()
    /// True while the drawer is open.
    var isDrawerPresented = false

    /// Opens a route and closes the drawer, which is what every row in it does. One place, so a row
    /// cannot close the drawer without going anywhere or push without closing it.
    func open(_ route: ShopRoute) {
        isDrawerPresented = false
        path.append(route)
    }

    func open(handle: String?) {
        open(.catalogue(handle: handle))
    }

    func open(rule: ShopRule) {
        open(.shop(rule))
    }
}
