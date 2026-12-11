import Foundation
import Testing
@testable import Ack

struct StorefrontDecodingTests {
    private func payload(amount: String = "349.99", currency: String = "ZAR") -> Data {
        let json = """
        {
          "data": {
            "collection": {
              "products": {
                "nodes": [
                  {
                    "id": "gid://shopify/Product/1",
                    "handle": "wrap-dress",
                    "title": "Wrap dress",
                    "availableForSale": true,
                    "priceRange": { "minVariantPrice": { "amount": "\(amount)", "currencyCode": "\(currency)" } },
                    "options": [
                      { "name": "Colour", "values": ["Black", "Navy"] },
                      { "name": "Size", "values": ["S", "M", "L"] }
                    ]
                  }
                ]
              }
            }
          }
        }
        """
        return Data(json.utf8)
    }

    @Test func decodesAProductFromAStorefrontPayload() throws {
        let products = try ShopifyStorefrontClient.decodeProducts(payload(), collection: .womenswear)

        #expect(products.count == 1)
        let product = try #require(products.first)
        #expect(product.title == "Wrap dress")
        #expect(product.handle == "wrap-dress")
        #expect(product.price == Decimal(34999) / 100)
        #expect(product.sizes == ["S", "M", "L"])
        #expect(product.collection == .womenswear)
        #expect(product.isAvailable)
    }

    @Test func dropsAProductPricedInAnotherCurrency() throws {
        let products = try ShopifyStorefrontClient.decodeProducts(payload(currency: "USD"), collection: .womenswear)

        #expect(products.isEmpty)
    }

    @Test func dropsAProductWhoseAmountDoesNotParse() throws {
        let products = try ShopifyStorefrontClient.decodeProducts(payload(amount: "price on request"), collection: .womenswear)

        #expect(products.isEmpty)
    }

    @Test func missingCollectionIsAnEmptyCatalogueRatherThanAFailure() throws {
        let json = #"{"data":{"collection":null}}"#

        let products = try ShopifyStorefrontClient.decodeProducts(Data(json.utf8), collection: .homeware)

        #expect(products.isEmpty)
    }

    @Test func malformedPayloadReportsADecodingError() {
        #expect(throws: StorefrontError.decoding) {
            try ShopifyStorefrontClient.decodeProducts(Data("not json".utf8), collection: .kids)
        }
    }

    @Test func unconfiguredClientRefusesToCallTheNetwork() async {
        let client = ShopifyStorefrontClient(configuration: nil)

        await #expect(throws: StorefrontError.notConfigured) {
            try await client.products(in: .womenswear)
        }
    }
}
