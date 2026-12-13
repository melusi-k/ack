import XCTest

/// After something goes into the bag, the product page has to offer the way there, and taking it has
/// to land on the bag: the bag is one of four tabs, and nothing on the page says which. The product
/// is opened inside the app's own tabs so the routing under test is the real one.
final class ProductAddToBagUITests: XCTestCase {
    func testAddingOffersTheBagAndTappingItLandsThere() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestShopProduct"]
        app.launch()

        // A size, then the add: the same two taps a shopper makes. A one-size product has no size to
        // choose and goes straight to the add.
        let size = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Size ")).firstMatch
        if size.exists { size.tap() }

        let add = app.buttons["add-to-bag"]
        XCTAssertTrue(add.exists, "The add bar is not on screen.")
        add.tap()

        let viewBag = app.buttons["view-bag"]
        XCTAssertTrue(viewBag.exists, "Nothing on the page offers the bag after an add.")
        XCTAssertLessThanOrEqual(
            viewBag.frame.maxY,
            app.windows.firstMatch.frame.maxY,
            "The offer to view the bag runs off the bottom of the screen."
        )

        viewBag.tap()

        XCTAssertTrue(
            app.buttons["Checkout"].exists,
            "Tapping the offer did not land on the bag."
        )
    }
}
