import XCTest

/// The bag used to be a dead end: a line showed what was in it and nothing else, so the only way to
/// look at the product again, change size or check stock was to find it again in the catalogue. This
/// test taps a line and asserts the product page is what opens. No waits and no retries: the tap
/// pushes the page, and if it does not, the link is wrong.
final class BagOpenProductUITests: XCTestCase {
    func testTappingABagLineOpensItsProduct() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestBag"]
        app.launch()

        let line = app.buttons["bag-line-open"].firstMatch
        XCTAssertTrue(line.exists, "A bag line is not tappable, so the bag is still a dead end.")

        line.tap()

        XCTAssertTrue(
            app.buttons["add-to-bag"].exists,
            "Tapping a bag line did not open the product page."
        )
    }
}
