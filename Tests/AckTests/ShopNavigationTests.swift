import Foundation
import Testing
@testable import Ack

/// The drawer is data plus one model, so what can go wrong is a wrong handle, a wrong order, a rule
/// that lets the wrong products in, or a row that closes the drawer without opening anything.
struct ShopNavigationTests {
    // MARK: - The drawer's data

    @Test func theShopsAreTheCuratedFiveInOrder() {
        #expect(ShopNavigation.shops.map(\.title) == [
            "Under R100", "Kids Under R100", "Baby Under R150", "Homeware Under R300", "The Summer Shop"
        ])
    }

    @Test func everyShopSaysItsRuleInWords() {
        #expect(ShopNavigation.shops.allSatisfy { $0.plainWords.isEmpty == false })
        #expect(ShopNavigation.shops.allSatisfy { $0.title.isEmpty == false })
    }

    @Test func everyDepartmentOpensOnAHandleAndOffersItsSubcategories() {
        #expect(ShopNavigation.departments.allSatisfy { $0.handle.isEmpty == false })
        #expect(ShopNavigation.departments.allSatisfy { $0.subcategories.isEmpty == false })
    }

    @Test func onlyTheWholeCatalogueShopHasNoScope() {
        let unscoped = ShopNavigation.shops.filter { $0.scope == nil }
        #expect(unscoped.map(\.title) == ["Under R100"])
    }

    @Test func aScopedShopPointsAtAHandleTheShopKnows() {
        let departmentHandles = Set(ShopNavigation.departments.map(\.handle))
        for shop in ShopNavigation.shops {
            guard let scope = shop.scope, shop.maxPrice != nil else { continue }
            #expect(departmentHandles.contains(scope), "\(shop.title) scopes \(scope), which is not a department")
        }
    }

    // MARK: - The rules

    @Test func aPriceCeilingKeepsTheProductAtTheCeilingAndDropsTheOneAboveIt() throws {
        let rule = try #require(ShopNavigation.shops.first { $0.title == "Under R100" })
        let ceiling = try #require(rule.maxPrice)
        // The ceiling comes from the rule rather than from a second literal, so the test cannot fail
        // on two spellings of the same price disagreeing in their last digit.
        let aCentOver = ceiling + (Decimal(string: "0.01") ?? 0)

        #expect(rule.matches(Self.product(price: ceiling)), "the ceiling itself is in the shop")
        #expect(rule.matches(Self.product(price: aCentOver)) == false, "a cent over is out")
        #expect(rule.matches(Self.product(price: ceiling / 2)))
    }

    @Test func aStockRuleDropsWhatCannotBeBought() throws {
        let rule = try #require(ShopNavigation.shops.first { $0.title == "Kids Under R100" })
        #expect(rule.matches(Self.product(price: 89.95, inStock: true)))
        #expect(rule.matches(Self.product(price: 89.95, inStock: false)) == false)
    }

    @Test func theHandleShopKeepsEveryProductInItsCollection() throws {
        let rule = try #require(ShopNavigation.shops.first { $0.title == "The Summer Shop" })
        #expect(rule.maxPrice == nil)
        #expect(rule.inStockOnly == false)
        #expect(rule.matches(Self.product(price: 1_299, inStock: false)))
    }

    // MARK: - The model

    @Test @MainActor func aRowClosesTheDrawerAndOpensOneRoute() {
        let navigation = ShopNavigationModel()
        navigation.isDrawerPresented = true

        navigation.open(handle: "beauty")

        #expect(navigation.isDrawerPresented == false)
        #expect(navigation.path.count == 1)
    }

    @Test @MainActor func aShopRowOpensTheShopRoute() throws {
        let navigation = ShopNavigationModel()
        let rule = try #require(ShopNavigation.shops.first)

        navigation.open(rule: rule)

        #expect(navigation.isDrawerPresented == false)
        #expect(navigation.path.count == 1)
    }

    // MARK: - The store

    @Test @MainActor func openingAShopFiltersTheGridToTheRuleAndDropsTheDepartment() async throws {
        let store = ShopStore(client: FixtureStorefrontClient(catalogue: [
            Self.product(price: 79.95, inStock: true, handles: ["kids"]),
            Self.product(price: 189.95, inStock: true, handles: ["kids"]),
            Self.product(price: 59.95, inStock: false, handles: ["kids"])
        ]))
        let rule = try #require(ShopNavigation.shops.first { $0.title == "Kids Under R100" })

        await store.openRule(rule)

        #expect(store.activeRule == rule)
        #expect(store.selectedDepartment == nil)
        #expect(store.screenTitle == "Kids Under R100")
        #expect(store.visibleProducts.map(\.price) == [79.95])
    }

    @Test @MainActor func choosingADepartmentLeavesTheShop() async throws {
        let store = ShopStore(client: FixtureStorefrontClient(catalogue: [
            Self.product(price: 79.95, inStock: true, handles: ["kids"])
        ]))
        let rule = try #require(ShopNavigation.shops.first { $0.title == "Kids Under R100" })
        await store.openRule(rule)

        await store.selectDepartment(nil)

        #expect(store.activeRule == nil)
    }

    // MARK: - Fixtures

    private static func product(
        price: Decimal,
        inStock: Bool = true,
        handles: [String] = ["kids"]
    ) -> Product {
        Product(
            id: "p-\(price)-\(inStock)-\(handles.joined(separator: "-"))",
            handle: "p",
            title: "Test product",
            collection: .kids,
            collectionHandles: handles,
            price: price,
            sizes: ["One size"],
            isAvailable: inStock,
            variants: [ProductVariant(id: "v1", size: "One size", isAvailable: inStock)]
        )
    }
}
