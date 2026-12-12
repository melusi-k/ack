import Foundation
import Testing
@testable import Ack

/// Guards the For You rows: the reference's titles, each row grounded in a real store collection,
/// and the wishlist row honest about what it knows.
struct ForYouRowsTests {
    @Test func theRowsCarryTheReferenceTitles() {
        #expect(ForYouRow.styles.title == "We found these styles for you")
        #expect(ForYouRow.littleOne.title == "For your little one")
        #expect(ForYouRow.looks.title == "Must see looks we created for you")
    }

    @Test func theStoreRowsDrawFromRealCollections() {
        #expect(ForYouRow.fromTheStore.map(\.collectionHandle) == [
            "promotions-online-only",
            "kids",
            "character-heritage-looks"
        ])
    }

    @Test func everyRowSaysWhereItCameFrom() {
        for row in ForYouRow.fromTheStore {
            #expect(row.subtitle.isEmpty == false, "\(row.title) does not say where its products come from")
        }
    }

    @Test func anEmptyWishlistHasNoSimilarRow() {
        #expect(ForYouRow.wishlistHandle(from: []) == nil)
    }

    @Test func theWishlistRowPicksTheCollectionMostOfTheSavedProductsShare() {
        let saved = [
            product(id: "1", handles: ["kids-younger-boys", "kids"]),
            product(id: "2", handles: ["kids", "kids-younger-boys"]),
            product(id: "3", handles: ["a-list"])
        ]
        // kids and kids-younger-boys tie on two; the alphabetically first handle wins, so the row
        // does not move between launches for the same wishlist.
        #expect(ForYouRow.wishlistHandle(from: saved) == "kids")
    }

    @Test func aWishlistOfOneCollectionNamesThatCollection() {
        let saved = [product(id: "1", handles: ["homeware"])]
        #expect(ForYouRow.wishlistHandle(from: saved) == "homeware")
    }

    @Test func savedProductsWithNoCollectionNameNoRow() {
        let saved = [product(id: "1", handles: [])]
        #expect(ForYouRow.wishlistHandle(from: saved) == nil)
    }

    private func product(id: String, handles: [String]) -> Product {
        Product(
            id: id,
            handle: "handle-\(id)",
            title: "Product \(id)",
            collection: .kids,
            collectionHandles: handles,
            price: 100
        )
    }
}
