import Foundation
import Testing
@testable import Ack

/// The floating notice on home: the words are given rather than composed, and the tap goes to the
/// store collection the notice is about, which is the store's own new arrivals.
struct HomeNoticeTests {
    @Test func theCardOpensTheStoreNewArrivalsCollection() {
        let notice = HomeNotice(message: "New season styles are in", collectionHandle: "new-arrivals")
        #expect(notice.collectionHandle == HomeTab.newArrivals.collectionHandle)
        #expect(HomeTab.newArrivals.collectionHandle == "new-arrivals")
    }

    @Test func theNewArrivalsPillIsTitledTheWayTheStoreTitlesIt() {
        #expect(HomeTab.newArrivals.title == "New Arrivals")
        #expect(HomeTab.newArrivals.isSelected == false, "The pill opens a collection, so it is not the selected one.")
    }

    @Test func everyPillIncludingTheNewOneOpensSomethingReal() {
        for tab in HomeTab.allCases where tab.isSelected == false {
            let opensSomething = tab.destination != .none
            #expect(opensSomething, "\(tab.title) opens nothing.")
        }
    }
}
