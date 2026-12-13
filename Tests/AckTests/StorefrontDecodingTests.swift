import Foundation
import Testing
@testable import Ack

struct StorefrontDecodingTests {
    /// A recorded collection-products response: one product, two size options, three variants, one
    /// of them out of stock, and a second page behind a cursor.
    private func pagePayload(
        amount: String = "349.99",
        currency: String = "ZAR",
        hasNextPage: Bool = true,
        endCursor: String? = "cursor-2"
    ) -> Data {
        let cursor = endCursor.map { "\"\($0)\"" } ?? "null"
        let json = """
        {
          "data": {
            "collection": {
              "products": {
                "pageInfo": { "hasNextPage": \(hasNextPage), "endCursor": \(cursor) },
                "nodes": [
                  {
                    "id": "gid://shopify/Product/1",
                    "handle": "wrap-dress",
                    "title": "Wrap dress",
                    "description": "A soft jersey wrap dress.",
                    "availableForSale": true,
                    "featuredImage": { "url": "https://cdn.shopify.com/wrap-dress.jpg" },
                    "priceRange": { "minVariantPrice": { "amount": "\(amount)", "currencyCode": "\(currency)" } },
                    "options": [
                      { "name": "Colour", "values": ["Black", "Navy"] },
                      { "name": "Size", "values": ["S", "M", "L"] }
                    ],
                    "variants": {
                      "nodes": [
                        {
                          "id": "gid://shopify/ProductVariant/1",
                          "availableForSale": true,
                          "quantityAvailable": 4,
                          "selectedOptions": [{ "name": "Size", "value": "S" }]
                        },
                        {
                          "id": "gid://shopify/ProductVariant/2",
                          "availableForSale": false,
                          "quantityAvailable": 0,
                          "selectedOptions": [{ "name": "Size", "value": "M" }]
                        },
                        {
                          "id": "gid://shopify/ProductVariant/3",
                          "availableForSale": true,
                          "selectedOptions": [{ "name": "Size", "value": "L" }]
                        }
                      ]
                    }
                  }
                ]
              }
            }
          }
        }
        """
        return Data(json.utf8)
    }

    @Test func decodesAProductPageFromACollectionPayload() throws {
        let page = try ShopifyStorefrontClient.decodeProductPage(pagePayload(), queriedHandle: "womenswear")

        #expect(page.products.count == 1)
        let product = try #require(page.products.first)
        #expect(product.title == "Wrap dress")
        #expect(product.handle == "wrap-dress")
        #expect(product.price == Decimal(34999) / 100)
        #expect(product.sizes == ["S", "M", "L"])
        #expect(product.descriptionText == "A soft jersey wrap dress.")
        #expect(product.imageURL?.absoluteString == "https://cdn.shopify.com/wrap-dress.jpg")
        #expect(product.collection == .womenswear)
        #expect(product.isAvailable)
        #expect(page.hasNextPage)
        #expect(page.endCursor == "cursor-2")
    }

    @Test func decodesVariantStockFromTheSamePayload() throws {
        let page = try ShopifyStorefrontClient.decodeProductPage(pagePayload(), queriedHandle: "womenswear")
        let product = try #require(page.products.first)

        #expect(product.variants.count == 3)
        #expect(product.variants.map(\.size) == ["S", "M", "L"])
        #expect(product.availableSizes == ["S", "L"])
        #expect(product.variants[0].quantityAvailable == 4)
        #expect(product.variants[2].quantityAvailable == nil)
        #expect(product.hasStock)
    }

    @Test func decodesATopLevelProductsPage() throws {
        let json = """
        { "data": { "products": { "pageInfo": { "hasNextPage": false, "endCursor": null }, "nodes": [] } } }
        """

        let page = try ShopifyStorefrontClient.decodeProductPage(Data(json.utf8), queriedHandle: nil)

        #expect(page.products.isEmpty)
        #expect(page.hasNextPage == false)
        #expect(page.endCursor == nil)
    }

    /// The store answers 200 with an `errors` array for a bad query, a throttled call or a field this
    /// API version does not have. Read as data, that body is a page with no products, which is how a
    /// live shop showed an empty shelf while the store was refusing every request.
    @Test func aGraphQLErrorIsReadFromTheBodyRatherThanAsAnEmptyPage() {
        let json = #"{"errors":[{"message":"Field 'featuredImage' doesn't exist on type 'Product'"}]}"#

        #expect(
            ShopifyStorefrontClient.graphQLErrorMessage(in: Data(json.utf8))
                == "Field 'featuredImage' doesn't exist on type 'Product'"
        )
    }

    @Test func aBodyWithNoErrorsHasNoGraphQLMessage() {
        #expect(ShopifyStorefrontClient.graphQLErrorMessage(in: pagePayload()) == nil)
    }

    @Test func dropsAProductPricedInAnotherCurrency() throws {
        let page = try ShopifyStorefrontClient.decodeProductPage(pagePayload(currency: "USD"), queriedHandle: "womenswear")

        #expect(page.products.isEmpty)
    }

    @Test func dropsAProductWhoseAmountDoesNotParse() throws {
        let page = try ShopifyStorefrontClient.decodeProductPage(
            pagePayload(amount: "price on request"),
            queriedHandle: "womenswear"
        )

        #expect(page.products.isEmpty)
    }

    @Test func aCollectionTheStoreDoesNotReturnIsReportedAsMissing() throws {
        let json = #"{"data":{"collection":null,"products":null}}"#

        let page = try ShopifyStorefrontClient.decodeProductPage(Data(json.utf8), queriedHandle: "beauty")

        #expect(page.products.isEmpty)
        #expect(page.collectionMissing)
    }

    @Test func anEmptyCollectionIsNotReportedAsMissing() throws {
        let json = #"{"data":{"collection":{"products":{"pageInfo":{"hasNextPage":false,"endCursor":null},"nodes":[]}}}}"#

        let page = try ShopifyStorefrontClient.decodeProductPage(Data(json.utf8), queriedHandle: "beauty")

        #expect(page.products.isEmpty)
        #expect(page.collectionMissing == false)
    }

    @Test func aProductCarriesEveryCollectionHandleTheStoreSentForIt() throws {
        let json = """
        {
          "data": {
            "collection": {
              "products": {
                "pageInfo": { "hasNextPage": false, "endCursor": null },
                "nodes": [
                  {
                    "id": "gid://shopify/Product/9",
                    "handle": "baby-jelly-500ml",
                    "title": "Baby Jelly 500ml",
                    "description": null,
                    "availableForSale": true,
                    "featuredImage": null,
                    "priceRange": { "minVariantPrice": { "amount": "74.95", "currencyCode": "ZAR" } },
                    "collections": { "nodes": [{ "handle": "beauty" }, { "handle": "beauty-baby-kids" }] },
                    "options": [],
                    "variants": { "nodes": [] }
                  }
                ]
              }
            }
          }
        }
        """

        let page = try ShopifyStorefrontClient.decodeProductPage(Data(json.utf8), queriedHandle: "beauty")
        let product = try #require(page.products.first)

        #expect(product.collectionHandles == ["beauty", "beauty-baby-kids"])
        #expect(product.collection == .other)
        #expect(page.collectionMissing == false)
    }

    @Test func malformedPayloadReportsADecodingError() {
        #expect(throws: StorefrontError.decoding) {
            try ShopifyStorefrontClient.decodeProductPage(Data("not json".utf8), queriedHandle: "kids")
        }
    }

    @Test func decodesCollectionsWithAndWithoutImages() throws {
        let json = """
        {
          "data": {
            "collections": {
              "nodes": [
                {
                  "id": "gid://shopify/Collection/1",
                  "handle": "womenswear",
                  "title": "Women",
                  "description": "Womenswear",
                  "image": { "url": "https://cdn.shopify.com/women.jpg" }
                },
                {
                  "id": "gid://shopify/Collection/2",
                  "handle": "menswear",
                  "title": "Men",
                  "description": null,
                  "image": null
                }
              ]
            }
          }
        }
        """

        let collections = try ShopifyStorefrontClient.decodeCollections(Data(json.utf8))

        #expect(collections.count == 2)
        #expect(collections[0].title == "Women")
        #expect(collections[0].descriptionText == "Womenswear")
        #expect(collections[0].imageURL?.absoluteString == "https://cdn.shopify.com/women.jpg")
        #expect(collections[1].descriptionText.isEmpty)
        #expect(collections[1].imageURL == nil)
    }

    @Test func unconfiguredClientRefusesToCallTheNetwork() async {
        let client = ShopifyStorefrontClient(configuration: nil)

        await #expect(throws: StorefrontError.notConfigured) {
            try await client.products(in: .womenswear)
        }
        await #expect(throws: StorefrontError.notConfigured) {
            try await client.collections(first: 4)
        }
    }
}

/// The products-by-id answer, which is what a bag asks for when it comes back from an earlier
/// launch. A null entry is the shop saying it no longer has that product, and it has to read as a
/// missing product rather than as a decoding failure.
@MainActor
struct ProductsByIDDecodingTests {
    @Test func aNullEntryReadsAsAMissingProduct() throws {
        let body = """
        {"data":{"nodes":[
          {"id":"gid://shopify/Product/1","handle":"leggings","title":"Long Legging Black",
           "description":null,"availableForSale":true,"featuredImage":null,
           "collections":{"nodes":[{"handle":"kids"}]},
           "priceRange":{"minVariantPrice":{"amount":"149.99","currencyCode":"ZAR"}},
           "options":[{"name":"Size","values":["5-6 YRS"]}],
           "variants":{"nodes":[{"id":"gid://shopify/ProductVariant/70","availableForSale":true,
             "quantityAvailable":3,"selectedOptions":[{"name":"Size","value":"5-6 YRS"}]}]}},
          null
        ]}}
        """
        let products = try ShopifyStorefrontClient.decodeProductsByID(Data(body.utf8))

        #expect(products.count == 1)
        #expect(products.first?.id == "gid://shopify/Product/1")
        #expect(products.first?.price == 149.99)
        #expect(products.first?.variants.first?.quantityAvailable == 3)
    }

    @Test func aBodyThatCannotBeReadIsADecodingError() {
        #expect(throws: StorefrontError.decoding) {
            _ = try ShopifyStorefrontClient.decodeProductsByID(Data("not json".utf8))
        }
    }
}
