import Foundation
import Testing
@testable import Ack

/// Guards the home screen's two navigation rows: the pills, which ship only the tabs that lead
/// somewhere real, and the department grid, which carries no tile that opens nothing.
struct HomeTabsAndGridTests {

    // MARK: - The pill row

    @Test func onlyTheTabsThatLeadSomewhereShip() {
        #expect(HomeTab.allCases.map(\.title) == ["Home", "For You", "Flash Sale", "New Arrivals", "Shop Edit"])
    }

    @Test func exactlyOnePillIsTheSelectedOne() {
        let selected = HomeTab.allCases.filter(\.isSelected)
        #expect(selected == [.home], "Home is the screen the row sits on and the only selected pill.")
    }

    @Test func everyPillButHomeOpensSomethingReal() {
        for tab in HomeTab.allCases where tab.isSelected == false {
            let opensSomething = tab.destination != .none
            #expect(opensSomething, "\(tab.title) opens nothing.")
        }
    }

    @Test func forYouOpensTheAppsOwnScreenRatherThanACollection() {
        #expect(HomeTab.forYou.destination == .forYou)
        #expect(HomeTab.forYou.collectionHandle == nil)
    }

    @Test func theStorePillsStillOpenTheirOwnCollections() {
        #expect(HomeTab.home.collectionHandle == nil)
        #expect(HomeTab.flashSale.collectionHandle == "sale")
        #expect(HomeTab.newArrivals.collectionHandle == "new-arrivals")
        #expect(HomeTab.shopEdit.collectionHandle == "the-resort-shop")
    }

    // MARK: - The department grid

    @Test func theGridHoldsNineDepartmentsInFiveColumns() {
        #expect(HomeDepartments.columns == 5)
        #expect(HomeDepartments.tiles.count == 9)
        #expect(HomeDepartments.tiles.map(\.title) == [
            "Women", "Baby", "Kids", "Connect", "Men",
            "Beauty", "Homeware", "CUBE", "School"
        ])
    }

    @Test func everyTileOpensADistinctCollection() {
        let handles = HomeDepartments.tiles.map(\.handle)
        #expect(Set(handles).count == handles.count, "Two tiles open the same collection: \(handles).")
        #expect(handles.allSatisfy { $0.isEmpty == false })
    }

    /// Financial Services is the reference's tenth tile and the store keeps it on a page, so it has
    /// no tile here: a tile that cannot open a catalogue would be a dead tap.
    @Test func financialServicesHasNoTile() {
        #expect(HomeDepartments.tiles.contains { $0.title.localizedCaseInsensitiveContains("financial") } == false)
    }
}

/// Guards the price a home row shows: the paying price, and the old price struck through only when
/// the store really marks the product down.
struct HomePriceTests {
    @Test func aProductWithoutACompareAtPriceShowsOnePrice() {
        let display = HomePrice.display(price: 129.99, compareAt: nil)
        #expect(display.price == Money.zar(129.99))
        #expect(display.wasPrice == nil)
        #expect(display.isReduced == false)
    }

    @Test func aMarkedDownProductShowsBothPrices() {
        let display = HomePrice.display(price: 129.99, compareAt: 219.99)
        #expect(display.price == Money.zar(129.99))
        #expect(display.wasPrice == Money.zar(219.99))
        #expect(display.isReduced)
    }

    /// A compare-at price that is not above the price is not a markdown, and showing it struck
    /// through would claim a saving the store is not offering.
    @Test func aCompareAtPriceAtOrBelowThePriceIsNotAMarkdown() {
        #expect(HomePrice.display(price: 129.99, compareAt: 129.99).wasPrice == nil)
        #expect(HomePrice.display(price: 129.99, compareAt: 99.99).wasPrice == nil)
    }

    @Test func theOldPriceIsSpokenAsWellAsDrawn() {
        let reduced = HomePrice.display(price: 129.99, compareAt: 219.99)
        #expect(reduced.accessibilityLabel(for: "Melton Coat") == "Melton Coat, \(Money.zar(129.99)), was \(Money.zar(219.99))")

        let plain = HomePrice.display(price: 129.99, compareAt: nil)
        #expect(plain.accessibilityLabel(for: "Melton Coat") == "Melton Coat, \(Money.zar(129.99))")
    }
}
