import Foundation
import Testing
@testable import Ack

/// The filter on its own, with no store and no view: every part of it, each part alone, and the
/// order it asks for.
struct ProductFilterTests {
    private let dress = Product(
        id: "1",
        handle: "wrap-dress",
        title: "Wrap dress",
        collection: .womenswear,
        price: 349.99,
        sizes: ["S", "M", "L"],
        variants: [
            ProductVariant(id: "1-S", size: "S", isAvailable: true, quantityAvailable: 4),
            ProductVariant(id: "1-M", size: "M", isAvailable: false, quantityAvailable: 0),
            ProductVariant(id: "1-L", size: "L", isAvailable: true, quantityAvailable: 2)
        ]
    )

    private let tee = Product(
        id: "2",
        handle: "cotton-tee",
        title: "Cotton crew tee",
        collection: .menswear,
        price: 129.99,
        sizes: ["S", "M"],
        variants: [
            ProductVariant(id: "2-S", size: "S", isAvailable: true, quantityAvailable: 9),
            ProductVariant(id: "2-M", size: "M", isAvailable: true, quantityAvailable: 3)
        ]
    )

    private let shorts = Product(
        id: "3",
        handle: "chino-shorts",
        title: "Chino shorts",
        collection: .menswear,
        price: 249.99,
        isAvailable: false,
        sizes: ["32"],
        variants: [ProductVariant(id: "3-32", size: "32", isAvailable: false, quantityAvailable: 0)]
    )

    private var catalogue: [Product] { [dress, tee, shorts] }

    @Test func aCollectionOnItsOwnNarrowsToThatDepartment() {
        var filter = ProductFilter()
        filter.collectionHandle = "menswear"

        #expect(catalogue.filter { filter.matches($0) }.map(\.id) == ["2", "3"])
    }

    @Test func aCollectionFilterMatchesTheStoresHandleNotTheAppsDepartment() {
        // A product can belong to several store collections at once, and the filter carries the
        // store's handle. Comparing the app's themed department instead would quietly match nothing.
        let dress = Product(
            id: "9",
            handle: "wrap-dress",
            title: "Wrap dress",
            collection: .womenswear,
            collectionHandles: ["women", "women-clothing"],
            price: 349.99
        )
        var filter = ProductFilter()
        filter.collectionHandle = "women-clothing"

        #expect(filter.matches(dress))
        filter.collectionHandle = "mens-clothing"
        #expect(filter.matches(dress) == false)
    }

    @Test func aPriceRangeOnItsOwnNarrowsByPrice() {
        var filter = ProductFilter()
        filter.priceRange = PriceRange(minimum: 100, maximum: 200)

        #expect(catalogue.filter { filter.matches($0) }.map(\.id) == ["2"])
    }

    @Test func availabilityOnItsOwnDropsWhatIsSoldOut() {
        var filter = ProductFilter()
        filter.inStockOnly = true

        #expect(catalogue.filter { filter.matches($0) }.map(\.id) == ["1", "2"])
    }

    @Test func aSizeMatchesStockAndNotJustTheSizeList() {
        var filter = ProductFilter()
        filter.sizes = ["M"]

        // The dress offers M and has none of it left; the tee has M in stock.
        #expect(dress.sizes.contains("M"))
        #expect(dress.hasStock(in: ["M"]) == false)
        #expect(catalogue.filter { filter.matches($0) }.map(\.id) == ["2"])
    }

    @Test func everyFilterTogetherNarrowsToTheOneProductThatFits() {
        var filter = ProductFilter()
        filter.collectionHandle = "womenswear"
        filter.sizes = ["S"]
        filter.priceRange = PriceRange(minimum: 300, maximum: 400)
        filter.inStockOnly = true

        #expect(catalogue.filter { filter.matches($0) }.map(\.id) == ["1"])
    }

    @Test func clearingFiltersKeepsTheChosenOrder() {
        var filter = ProductFilter()
        filter.collectionHandle = "womenswear"
        filter.sizes = ["S"]
        filter.priceRange = PriceRange(minimum: 0, maximum: 100)
        filter.inStockOnly = true
        filter.sort = .priceHighToLow

        filter.clear()

        #expect(filter.isClear)
        #expect(filter.activeCount == 0)
        #expect(filter.sort == .priceHighToLow)
    }

    @Test func theActiveCountCountsEachFilterOnce() {
        var filter = ProductFilter()
        #expect(filter.activeCount == 0)

        filter.sizes = ["S", "M"]
        #expect(filter.activeCount == 1)

        filter.inStockOnly = true
        filter.priceRange = PriceRange(minimum: 100)
        #expect(filter.activeCount == 3)
    }

    @Test func bothPriceOrdersSortTheCatalogue() {
        #expect(catalogue.ordered(by: .priceLowToHigh).map(\.id) == ["2", "3", "1"])
        #expect(catalogue.ordered(by: .priceHighToLow).map(\.id) == ["1", "3", "2"])
    }

    @Test func relevanceLeavesTheStoresOwnOrderAlone() {
        #expect(catalogue.ordered(by: .relevance).map(\.id) == ["1", "2", "3"])
    }

    @Test func theQueryCarriesTheWordsAndWhatTheStoreCanAnswer() {
        var filter = ProductFilter()
        filter.inStockOnly = true
        filter.priceRange = PriceRange(minimum: 100, maximum: 300)

        #expect(
            filter.storefrontQuery(text: "  denim  ")
                == "denim AND available_for_sale:true AND variants.price:>=100 AND variants.price:<=300"
        )
    }

    @Test func aFilterWithoutWordsIsStillAQuery() {
        var filter = ProductFilter()
        filter.inStockOnly = true

        #expect(filter.storefrontQuery(text: "   ") == "available_for_sale:true")
    }

    @Test func anOpenEndedPriceRangeAsksOnlyForAMinimum() {
        var filter = ProductFilter()
        filter.priceRange = PriceRange(minimum: 500)

        #expect(filter.storefrontQuery(text: "") == "variants.price:>=500")
    }

    @Test func theSortAsksTheStoreForKeyAndDirection() {
        #expect(ProductSort.priceLowToHigh.storefrontSortKey(isSearching: true) == "PRICE")
        #expect(ProductSort.priceLowToHigh.isDescending == false)
        #expect(ProductSort.priceHighToLow.isDescending)
        #expect(ProductSort.relevance.storefrontSortKey(isSearching: true) == "RELEVANCE")
        #expect(ProductSort.relevance.storefrontSortKey(isSearching: false) == nil)
    }

    /// A recorded search response: the products connection at the top level, the way the store answers
    /// a search rather than a collection.
    @Test func aSearchResponseIsDecodedLikeAFeedPage() throws {
        let json = """
        {
          "data": {
            "products": {
              "pageInfo": { "hasNextPage": false, "endCursor": null },
              "nodes": [
                {
                  "id": "gid://shopify/Product/9",
                  "handle": "toughies-pre-girls-shoes-black",
                  "title": "Toughies Pre Girls Shoes Black",
                  "description": "A pre-schooler shoe with a buckle strap.",
                  "availableForSale": true,
                  "featuredImage": { "url": "https://cdn.shopify.com/toughies.jpg" },
                  "priceRange": { "minVariantPrice": { "amount": "309.95", "currencyCode": "ZAR" } },
                  "options": [{ "name": "Size", "values": ["9", "10"] }],
                  "variants": {
                    "nodes": [
                      {
                        "id": "gid://shopify/ProductVariant/91",
                        "availableForSale": true,
                        "quantityAvailable": 5,
                        "selectedOptions": [{ "name": "Size", "value": "9" }]
                      },
                      {
                        "id": "gid://shopify/ProductVariant/92",
                        "availableForSale": false,
                        "quantityAvailable": 0,
                        "selectedOptions": [{ "name": "Size", "value": "10" }]
                      }
                    ]
                  }
                }
              ]
            }
          }
        }
        """

        let page = try ShopifyStorefrontClient.decodeProductPage(Data(json.utf8), collection: .other)

        #expect(page.products.count == 1)
        #expect(page.products.first?.title == "Toughies Pre Girls Shoes Black")
        #expect(page.products.first?.price == Decimal(string: "309.95"))
        #expect(page.products.first?.hasStock(in: ["9"]) == true)
        #expect(page.products.first?.hasStock(in: ["10"]) == false)
        #expect(page.hasNextPage == false)
        #expect(page.endCursor == nil)
    }
}
