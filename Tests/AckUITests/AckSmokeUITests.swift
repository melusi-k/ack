import XCTest

final class AckSmokeUITests: XCTestCase {
    @MainActor
    func testEveryTabOpensAndAnEmptyBagSaysSo() {
        let app = XCUIApplication()
        app.launch()

        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 20))
        for tab in ["Shop", "Search", "Bag", "Account"] {
            XCTAssertTrue(tabBar.buttons[tab].exists, "Missing \(tab) tab")
        }

        tabBar.buttons["Bag"].tap()
        XCTAssertTrue(app.staticTexts["Your bag is empty"].waitForExistence(timeout: 5))
    }
}
