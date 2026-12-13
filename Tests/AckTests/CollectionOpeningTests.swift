import Foundation
import Testing
@testable import Ack

/// The catalogue has to open the collection a route names, even when that collection is not one of
/// the app's departments. The home notice points at the store's new arrivals, which is exactly that
/// case: before this, the screen fell back to the whole shop under a pill that promised otherwise.
private struct RecordingClient: StorefrontClient, @unchecked Sendable {
    let asked = Asked()

    func collections(first: Int) async throws -> [StorefrontCollection] { [] }

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        asked.record(handle)
        return .empty
    }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        .empty
    }

    func products(ids: [String]) async throws -> [Product] { [] }
}

private final class Asked: @unchecked Sendable {
    private var handles: [String?] = []
    private let lock = NSLock()

    func record(_ handle: String?) {
        lock.lock()
        defer { lock.unlock() }
        handles.append(handle)
    }

    /// The last collection handle the catalogue asked for, if it asked for one at all.
    var lastHandle: String? {
        lock.lock()
        defer { lock.unlock() }
        return handles.compactMap { $0 }.last
    }
}

@MainActor
struct CollectionOpeningTests {
    @Test func theCatalogueAsksTheStoreForTheCollectionItWasGiven() async {
        let client = RecordingClient()
        let shop = ShopStore(client: client)
        await shop.selectCollection("new-arrivals")
        #expect(client.asked.lastHandle == "new-arrivals")
        #expect(shop.canFilterCatalogue, "A collection can be filtered by the store; the whole shop cannot.")
    }

    @Test func theNewArrivalsPillNamesACollectionThatIsNotADepartment() {
        #expect(ShopNavigation.department(for: "new-arrivals") == nil)
        #expect(HomeTab.newArrivals.collectionHandle == "new-arrivals")
    }
}
