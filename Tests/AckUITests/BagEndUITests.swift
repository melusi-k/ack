import XCTest

/// The checkout bar floats over the bag list, so the end of the list has to clear it. This test
/// opens a bag long enough to scroll, scrolls it to the end, and asserts the last line's label and
/// price are on screen above the bar. There are no waits and no retries on purpose: if this ever
/// needs one, the list's inset is wrong and the inset is what to fix.
final class BagEndUITests: XCTestCase {
    func testTheLastBagLineSitsAboveTheCheckoutBar() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestBag"]
        app.launch()

        app.swipeUp()
        app.swipeUp()

        let label = app.staticTexts["No longer in the shop"]
        // The price is matched on the amount alone, so the test does not depend on which space the
        // money formatter puts between the rand sign and the cents.
        let price = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "249,99")).firstMatch
        let checkout = app.buttons["Checkout"]

        XCTAssertTrue(label.exists, "The dead line's label is not on screen after scrolling to the end.")
        XCTAssertTrue(price.exists, "The dead line's price is not on screen after scrolling to the end.")
        XCTAssertTrue(checkout.exists, "The checkout bar is not on screen.")

        XCTAssertLessThanOrEqual(price.frame.maxY, checkout.frame.minY, "The last line's price is behind the checkout bar.")
        XCTAssertLessThanOrEqual(label.frame.maxY, checkout.frame.minY, "The last line's label is behind the checkout bar.")
    }
}
