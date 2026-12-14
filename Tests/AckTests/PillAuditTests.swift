import Foundation
import Testing
@testable import Ack

/// Records what the audit asked the store, so a test can prove it asked about every pill and asked
/// the empty ones a second time.
private actor AuditRecorder {
    private(set) var handles: [String] = []

    func record(_ handle: String) {
        handles.append(handle)
    }

    func timesAsked(_ handle: String) -> Int {
        handles.filter { $0 == handle }.count
    }
}

/// A store that answers every handle with one product, except the handles named as empty, which
/// answer with nothing the first time and one product after that.
private struct AuditStorefrontClient: StorefrontClient {
    let recorder: AuditRecorder
    let emptyFirstTime: Set<String>

    func collections(first: Int) async throws -> [StorefrontCollection] { [] }

    func products(inCollection handle: String?, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        let handle = handle ?? ""
        await recorder.record(handle)
        if emptyFirstTime.contains(handle) {
            let asked = await recorder.timesAsked(handle)
            guard asked > 1 else {
                return ProductPage(products: [], hasNextPage: false, endCursor: nil)
            }
        }
        let product = Product.fixtureCatalogue[0]
        return ProductPage(products: [product], hasNextPage: true, endCursor: "next")
    }

    func searchProducts(text: String, filter: ProductFilter, first: Int, after: String?) async throws -> ProductPage {
        ProductPage.empty
    }
}

@MainActor
struct PillAuditTests {
    @Test func theAuditCoversEveryPillAndEverySubcategory() {
        let expected = ShopNavigation.departments.reduce(0) { total, department in
            total + 1 + department.subcategories.count
        }
        let handles = ShopStore.pillAuditHandles.map(\.handle)

        #expect(handles.count == expected)
        #expect(Set(handles).count == handles.count)
        #expect(handles.first == "mens")
        #expect(handles.contains("women-clothing"))
        #expect(handles.contains("beauty-makeup"))
    }

    @Test func anAnswerSaysWhatTheStoreSaid() {
        #expect(ShopStore.pillAuditAnswer(for: nil) == "not asked")
        #expect(ShopStore.pillAuditAnswer(for: .missing(collection: "women")) == "not in this channel")
        #expect(ShopStore.pillAuditAnswer(for: ProductPage.empty) == "0 products")
        #expect(
            ShopStore.pillAuditAnswer(
                for: ProductPage(products: [Product.fixtureCatalogue[0]], hasNextPage: true, endCursor: "c")
            ) == "1+ products"
        )
        #expect(
            ShopStore.pillAuditAnswer(
                for: ProductPage(products: [Product.fixtureCatalogue[0]], hasNextPage: false, endCursor: nil)
            ) == "1 products"
        )
        #expect(ShopStore.pillAuditAnswer(for: nil, error: "The shop could not be reached.") == "failed: The shop could not be reached.")
    }

    @Test func theAuditAsksAboutEveryHandleOnce() async {
        let recorder = AuditRecorder()
        let store = ShopStore(client: AuditStorefrontClient(recorder: recorder, emptyFirstTime: []), products: [])

        await store.runPillAuditForCapture()

        let asked = await recorder.handles
        #expect(asked.count == ShopStore.pillAuditHandles.count)
        #expect(store.pillAuditLines.count == ShopStore.pillAuditHandles.count)
        #expect(store.pillAuditLines.allSatisfy { $0.answer == "1+ products" })
    }

    @Test func anEmptyAnswerIsAskedAgainAndTheLineSaysSo() async {
        let recorder = AuditRecorder()
        let store = ShopStore(
            client: AuditStorefrontClient(recorder: recorder, emptyFirstTime: ["women"]),
            products: []
        )

        await store.runPillAuditForCapture()

        #expect(await recorder.timesAsked("women") == 2)
        let line = store.pillAuditLines.first { $0.handle == "women" }
        #expect(line?.answer == "1+ products (second pass)")
        let others = store.pillAuditLines.filter { $0.handle != "women" }
        #expect(others.allSatisfy { $0.answer == "1+ products" })
    }
}
