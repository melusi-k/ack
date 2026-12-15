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

    /// The layout has to hold at the largest text size, not only at the default one.
    ///
    /// Each assertion is one of the faults the largest size exposed: four tab titles that wrapped
    /// and collided inside a bar that grew over the screen, department names cut to "Wo...", the
    /// notice covering the pill row, and an A-List panel that did not grow to hold its own lines.
    @MainActor
    func testTheLayoutHoldsAtTheLargestTextSize() {
        let app = XCUIApplication()
        app.launchArguments += [
            "-UIPreferredContentSizeCategoryName",
            UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue
        ]
        app.launch()

        let bar = app.descendants(matching: .any).matching(identifier: "tab-bar").firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 20), "The tab bar did not appear")
        XCTAssertLessThanOrEqual(
            bar.frame.height,
            110,
            "The tab bar grew to \(bar.frame.height) at the largest text size, so its titles are wrapping inside it"
        )

        let tabs = ["tab-shop", "tab-search", "tab-bag", "tab-account"].map { app.buttons[$0] }
        for tab in tabs {
            XCTAssertTrue(tab.exists, "A tab item is missing at the largest text size")
        }
        for first in 0..<tabs.count {
            for second in (first + 1)..<tabs.count {
                XCTAssertFalse(
                    tabs[first].frame.intersects(tabs[second].frame),
                    "Two tab items overlap at the largest text size: \(tabs[first].frame) and \(tabs[second].frame)"
                )
            }
        }

        let tile = app.descendants(matching: .any).matching(identifier: "department-women").firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 20), "No department tile at the largest text size")
        XCTAssertGreaterThanOrEqual(
            tile.frame.width,
            150,
            "A department tile is \(tile.frame.width) wide at the largest text size, too narrow for its name"
        )
        XCTAssertGreaterThanOrEqual(
            tile.frame.height,
            110,
            "A department tile is \(tile.frame.height) tall at the largest text size, so its name has no room"
        )

        let notice = app.descendants(matching: .any).matching(identifier: "home-notice").firstMatch
        let pills = app.descendants(matching: .any).matching(identifier: "home-pills").firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: 20), "No home notice at the largest text size")
        XCTAssertTrue(pills.waitForExistence(timeout: 20), "No pill row at the largest text size")
        XCTAssertLessThanOrEqual(
            notice.frame.maxY,
            pills.frame.minY + 0.5,
            "The notice covers the pill row: notice \(notice.frame), pills \(pills.frame)"
        )

        let hero = app.descendants(matching: .any).matching(identifier: "home-hero").firstMatch
        var scrolls = 0
        while hero.exists == false && scrolls < 4 {
            app.swipeUp()
            scrolls += 1
        }
        XCTAssertTrue(hero.exists, "The A-List panel never appeared while scrolling at the largest text size")
        if hero.exists {
            XCTAssertGreaterThanOrEqual(
                hero.frame.height,
                200,
                "The A-List panel is \(hero.frame.height) tall at the largest text size, so its lines are being cut"
            )
        }
    }

    /// The pinned bars stay out of the way at the largest text size. The bag's bar is the one that
    /// took the whole screen and cut its own copy; the product page's bar is the one that sat over
    /// the page.
    @MainActor
    func testThePinnedBarsStayCompactAtTheLargestTextSize() {
        let app = XCUIApplication()
        app.launchArguments += [
            "-UIPreferredContentSizeCategoryName",
            UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue,
            "-uiTestBag"
        ]
        app.launch()

        let checkout = app.buttons["bag-checkout"]
        XCTAssertTrue(checkout.waitForExistence(timeout: 25), "No checkout button at the largest text size")
        XCTAssertLessThanOrEqual(
            checkout.frame.height,
            160,
            "The checkout bar grew to \(checkout.frame.height) at the largest text size"
        )

        let firstLine = app.descendants(matching: .any).matching(identifier: "bag-line-title").firstMatch
        XCTAssertTrue(firstLine.waitForExistence(timeout: 25), "No bag line at the largest text size")
        XCTAssertLessThanOrEqual(
            firstLine.frame.maxY,
            checkout.frame.minY,
            "The first bag line is behind the checkout bar: line \(firstLine.frame), button \(checkout.frame)"
        )
        // At this size the title sat in the column beside the photo, three words wide, and wrapped to
        // "Tou / ghe / es...". The row stacks, so the words start at the row's own leading edge with
        // the photo above them; a title that begins past it is back in a squeezed column.
        XCTAssertLessThanOrEqual(
            firstLine.frame.minX,
            60,
            "The bag line's title starts at \(firstLine.frame.minX) at the largest text size, beside a photo column rather than under it"
        )

        app.terminate()

        let product = XCUIApplication()
        product.launchArguments += [
            "-UIPreferredContentSizeCategoryName",
            UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue,
            "-uiTestShopProduct"
        ]
        product.launch()

        let addToBag = product.buttons["add-to-bag"]
        XCTAssertTrue(addToBag.waitForExistence(timeout: 30), "No add-to-bag button at the largest text size")
        // The button's own label wraps to two lines at this size, so the bound is not the button's
        // natural height: it is the bar not swallowing the page, which is what it did when it
        // carried the note and the hand-off sentence as well.
        XCTAssertLessThanOrEqual(
            addToBag.frame.height,
            200,
            "The product page's bar grew to \(addToBag.frame.height) at the largest text size"
        )
    }
}
