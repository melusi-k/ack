import XCTest

final class AckSmokeUITests: XCTestCase {
    @MainActor
    func testEveryTabOpensAndAnEmptyBagSaysSo() {
        let app = XCUIApplication()
        app.launch()

        // The app draws its own tab bar: iOS 26's system bar is glass and takes its colour from
        // whatever scrolls under it, so the items are buttons with identifiers rather than
        // elements of a `tabBars` container.
        XCTAssertTrue(app.buttons["tab-shop"].waitForExistence(timeout: 20), "The tab bar did not appear")
        for tab in ["shop", "search", "bag", "account"] {
            XCTAssertTrue(app.buttons["tab-\(tab)"].exists, "Missing \(tab) tab")
        }

        app.buttons["tab-bag"].tap()
        XCTAssertTrue(app.staticTexts["Your bag is empty"].waitForExistence(timeout: 5))
    }
}
