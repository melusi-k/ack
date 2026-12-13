import XCTest

/// The product page has to show the product and the price, and its bottom bar has to sit inside the
/// screen. Both were wrong in a capture: the photo was cropped to fill, so the shoe was cut off at
/// both edges and took the whole screen, and the note under the bar ran off the bottom edge. No
/// waits and no retries here: if either regresses, the layout is what is wrong.
final class ProductPageLayoutUITests: XCTestCase {
    func testTheProductPageShowsItsPriceWithoutScrolling() {
        let app = openFirstBagLineProduct()

        let price = app.staticTexts
            .containing(NSPredicate(format: "label CONTAINS %@", "199,99"))
            .firstMatch
        XCTAssertTrue(price.exists, "The price is not on screen without scrolling.")
        XCTAssertLessThanOrEqual(
            price.frame.maxY,
            app.windows.firstMatch.frame.maxY,
            "The price is below the bottom of the screen."
        )
    }

    func testTheBottomBarAndItsNoteSitInsideTheScreen() {
        let app = openFirstBagLineProduct()

        let button = app.buttons["add-to-bag"]
        XCTAssertTrue(button.exists, "The add bar is not on screen.")
        XCTAssertLessThanOrEqual(
            button.frame.maxY,
            app.windows.firstMatch.frame.maxY,
            "The add button runs off the bottom of the screen."
        )

        let note = app.staticTexts["Choose a size to add this product to the bag."]
        XCTAssertTrue(note.exists, "The note under the add bar is not on screen.")
        XCTAssertLessThanOrEqual(
            note.frame.maxY,
            app.windows.firstMatch.frame.maxY,
            "The note under the add bar is clipped by the bottom edge."
        )
    }

    /// The product page reached the way a shopper reaches it: a line in their bag.
    private func openFirstBagLineProduct() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestBag"]
        app.launch()
        app.buttons["bag-line-open"].firstMatch.tap()
        return app
    }
}
