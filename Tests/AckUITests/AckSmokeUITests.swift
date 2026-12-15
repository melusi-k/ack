import UIKit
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

    /// The floating notice must clear the wordmark, at the default text size and at the largest.
    /// It is anchored to the feed rather than to the screen for exactly this, and a layout change
    /// that puts it back over the header fails here.
    @MainActor
    func testTheHomeNoticeClearsTheWordmark() {
        let sizes = [UIContentSizeCategory.large, .accessibilityExtraExtraExtraLarge]

        for size in sizes {
            let app = XCUIApplication()
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", size.rawValue]
            app.launch()

            let wordmark = app.images["home-wordmark"]
            XCTAssertTrue(wordmark.waitForExistence(timeout: 20), "No wordmark at \(size.rawValue)")

            let notice = app.descendants(matching: .any).matching(identifier: "home-notice").firstMatch
            XCTAssertTrue(notice.waitForExistence(timeout: 20), "No home notice at \(size.rawValue)")

            XCTAssertGreaterThanOrEqual(
                notice.frame.minY,
                wordmark.frame.maxY,
                "The notice covers the wordmark at \(size.rawValue): notice \(notice.frame), wordmark \(wordmark.frame)"
            )

            app.terminate()
        }
    }
}
