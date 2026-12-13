import Foundation
import Testing
@testable import Ack

/// The store's photography, from the recorded shape of a products page: every photo the store sent,
/// in its order, and the featured image on its own when that is all there is.
struct ProductGalleryTests {
    /// A recorded page for one product with three photos and its description in both forms.
    private func payload(images: String?, featuredImage: String? = #"{ "url": "https://cdn.shopify.com/shoe-1.webp" }"#) -> Data {
        let imagesField = images.map { #""images": \#($0),"# } ?? ""
        let featuredField = featuredImage.map { #""featuredImage": \#($0),"# } ?? ""
        let json = """
        {
          "data": {
            "products": {
              "pageInfo": { "hasNextPage": false, "endCursor": null },
              "nodes": [
                {
                  "id": "gid://shopify/Product/234258",
                  "handle": "toughees-black-school-shoes",
                  "title": "Toughees Black School Shoes",
                  "description": "Step into confidence. Product Information Durable upper",
                  "descriptionHtml": "<p>Step into confidence.</p><h5>Product Information</h5><ul><li>Durable upper</li></ul>",
                  \(imagesField)
                  \(featuredField)
                  "availableForSale": true,
                  "priceRange": { "minVariantPrice": { "amount": "309.95", "currencyCode": "ZAR" } },
                  "options": [{ "name": "Size", "values": ["12", "13"] }],
                  "variants": {
                    "nodes": [
                      {
                        "id": "gid://shopify/ProductVariant/1",
                        "availableForSale": true,
                        "selectedOptions": [{ "name": "Size", "value": "12" }]
                      }
                    ]
                  }
                }
              ]
            }
          }
        }
        """
        return Data(json.utf8)
    }

    private let threePhotos = """
    { "nodes": [
      { "url": "https://cdn.shopify.com/shoe-1.webp" },
      { "url": "https://cdn.shopify.com/shoe-2.webp" },
      { "url": "https://cdn.shopify.com/shoe-3.webp" }
    ] }
    """

    @Test func keepsEveryPhotoInTheStoresOrder() throws {
        let page = try ShopifyStorefrontClient.decodeProductPage(payload(images: threePhotos), queriedHandle: nil)
        let product = try #require(page.products.first)

        #expect(product.photoURLs.map(\.absoluteString) == [
            "https://cdn.shopify.com/shoe-1.webp",
            "https://cdn.shopify.com/shoe-2.webp",
            "https://cdn.shopify.com/shoe-3.webp"
        ])
        // The featured image stays the product's single image, so every screen that only wants one
        // keeps working unchanged.
        #expect(product.imageURL?.absoluteString == "https://cdn.shopify.com/shoe-1.webp")
    }

    @Test func fallsBackToTheFeaturedImageWhenTheStoreSendsNoList() throws {
        let page = try ShopifyStorefrontClient.decodeProductPage(payload(images: nil), queriedHandle: nil)
        let product = try #require(page.products.first)

        #expect(product.imageURLs == nil)
        #expect(product.photoURLs.map(\.absoluteString) == ["https://cdn.shopify.com/shoe-1.webp"])
    }

    /// A product whose only photography is its list still has a gallery, and its single image is the
    /// first photo rather than nothing.
    @Test func takesTheFirstPhotoAsTheProductsImageWhenThereIsNoFeaturedImage() throws {
        let page = try ShopifyStorefrontClient.decodeProductPage(
            payload(images: threePhotos, featuredImage: nil),
            queriedHandle: nil
        )
        let product = try #require(page.products.first)

        #expect(product.imageURL?.absoluteString == "https://cdn.shopify.com/shoe-1.webp")
        #expect(product.photoURLs.count == 3)
    }

    /// An empty list is not a gallery: the featured image is the one photo shown.
    @Test func treatsAnEmptyListAsNoList() throws {
        let page = try ShopifyStorefrontClient.decodeProductPage(
            payload(images: #"{ "nodes": [] }"#),
            queriedHandle: nil
        )
        let product = try #require(page.products.first)

        #expect(product.photoURLs.map(\.absoluteString) == ["https://cdn.shopify.com/shoe-1.webp"])
    }

    /// The page draws the store's own description breaks, not the flattened field.
    @Test func decodesTheDescriptionAtTheStoresBreaks() throws {
        let page = try ShopifyStorefrontClient.decodeProductPage(payload(images: threePhotos), queriedHandle: nil)
        let product = try #require(page.products.first)

        #expect(product.descriptionHTML?.contains("<h5>") == true)
        #expect(product.descriptionBlocks == [
            .paragraph("Step into confidence."),
            .heading("Product Information"),
            .bullet("Durable upper")
        ])
    }
}
