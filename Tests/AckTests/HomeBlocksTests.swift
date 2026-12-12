import Foundation
import Testing
@testable import Ack

/// Guards the home screen's two content sources: the capture that ships, and the metaobject
/// reader that takes over when the shop publishes the blocks.
struct HomeBlocksTests {

    /// `<checkout>/Tests/AckTests/HomeBlocksTests.swift` -> `<checkout>`.
    private static var checkout: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    // MARK: - The capture that ships

    @Test func theCapturedFeedDecodesAndIsOrdered() async throws {
        let url = Self.checkout.appending(path: "Sources/Ack/Resources/home-blocks.json")
        let source = try CapturedHomeContentSource.load(from: url)

        let blocks = try await source.blocks()

        #expect(blocks.count >= 5, "The captured feed lost blocks: \(blocks.count).")
        #expect(blocks.map(\.position) == blocks.map(\.position).sorted(), "The feed is not in position order.")
        #expect(Set(blocks.map(\.kind)) == Set(HomeBlock.Kind.allCases), "Every block kind must have an example in the capture.")

        for block in blocks {
            #expect(block.heading.isEmpty == false, "\(block.kind) has no heading.")
            #expect(block.sourceURL != nil, "\(block.kind) does not record where it came from.")
        }

        let carousels = blocks.filter { $0.kind == .carousel }
        #expect(carousels.allSatisfy { $0.collectionHandle?.isEmpty == false }, "A carousel without a collection cannot load products.")

        let categoryStrip = try #require(blocks.first { $0.kind == .categoryStrip })
        #expect(categoryStrip.tiles.count >= 3, "The category strip needs tiles to be a strip.")
        #expect(categoryStrip.tiles.allSatisfy { $0.collectionHandle.isEmpty == false })
    }

    /// A captured price is stale the moment it ships, so a heading may not carry one.
    @Test func noCapturedHeadingCarriesAPrice() async throws {
        let url = Self.checkout.appending(path: "Sources/Ack/Resources/home-blocks.json")
        let blocks = try await CapturedHomeContentSource.load(from: url).blocks()

        let priced = blocks.filter { $0.heading.range(of: #"R\s?\d"#, options: .regularExpression) != nil }
        #expect(priced.isEmpty, "These headings name a price: \(priced.map(\.heading)).")
    }

    // MARK: - The metaobject the shop will publish

    @Test func theMetaobjectEntriesBecomeBlocks() throws {
        let blocks = try MetaobjectHomeContentSource.decode(Self.recordedResponse)

        #expect(blocks.count == 2, "Inactive and empty entries must be dropped, leaving 2.")
        #expect(blocks.map(\.heading) == ["Spring Shop", "New Arrivals"])
        #expect(blocks.map(\.position) == [1, 2])

        let hero = try #require(blocks.first)
        #expect(hero.kind == .hero)
        #expect(hero.imageURL?.absoluteString == "https://cdn.shopify.com/hero.jpg")
        #expect(
            hero.mobileImageURL?.absoluteString == "https://cdn.shopify.com/hero-phone.jpg",
            "The phone artwork field must reach the block."
        )

        let carousel = blocks[1]
        #expect(carousel.kind == .carousel)
        #expect(carousel.collectionHandle == "new-arrivals", "A collection link must give the carousel something to read.")
        #expect(carousel.imageURL == nil)
        #expect(carousel.mobileImageURL == nil, "A block without phone artwork must stay nil, not empty.")
    }

    @Test func aStoreThatCannotBeReadIsReportedNotSwallowed() async {
        let source = MetaobjectHomeContentSource(loader: FailingLoader())

        await #expect(throws: HomeContentError.storeUnreadable) {
            _ = try await source.blocks()
        }
    }

    // MARK: - A recorded response, the shape the Storefront API returns

    private static let recordedResponse = Data("""
    {
      "data": {
        "metaobjects": {
          "nodes": [
            {
              "id": "gid://shopify/Metaobject/3",
              "handle": "spring-shop",
              "fields": [
                { "key": "kind", "value": "hero", "type": "single_line_text_field" },
                { "key": "heading", "value": "Spring Shop", "type": "single_line_text_field" },
                {
                  "key": "image",
                  "value": "gid://shopify/MediaImage/1",
                  "type": "file_reference",
                  "reference": { "image": { "url": "https://cdn.shopify.com/hero.jpg", "altText": null } }
                },
                {
                  "key": "mobile_image",
                  "value": "gid://shopify/MediaImage/2",
                  "type": "file_reference",
                  "reference": { "image": { "url": "https://cdn.shopify.com/hero-phone.jpg", "altText": null } }
                },
                { "key": "link", "value": "https://www.ackermans.co.za/collections/spring", "type": "url" },
                { "key": "position", "value": "1", "type": "number_integer" },
                { "key": "active", "value": "true", "type": "boolean" }
              ]
            },
            {
              "id": "gid://shopify/Metaobject/1",
              "handle": "new-arrivals",
              "fields": [
                { "key": "kind", "value": "carousel", "type": "single_line_text_field" },
                { "key": "heading", "value": "New Arrivals", "type": "single_line_text_field" },
                { "key": "link", "value": "https://www.ackermans.co.za/collections/new-arrivals", "type": "url" },
                { "key": "position", "value": "2", "type": "number_integer" },
                { "key": "active", "value": "true", "type": "boolean" }
              ]
            },
            {
              "id": "gid://shopify/Metaobject/2",
              "handle": "retired-promo",
              "fields": [
                { "key": "kind", "value": "promo", "type": "single_line_text_field" },
                { "key": "heading", "value": "Retired promo", "type": "single_line_text_field" },
                { "key": "position", "value": "0", "type": "number_integer" },
                { "key": "active", "value": "false", "type": "boolean" }
              ]
            },
            {
              "id": "gid://shopify/Metaobject/4",
              "handle": "half-filled",
              "fields": [
                { "key": "kind", "value": "promo", "type": "single_line_text_field" },
                { "key": "heading", "value": "   ", "type": "single_line_text_field" },
                { "key": "position", "value": "3", "type": "number_integer" },
                { "key": "active", "value": "true", "type": "boolean" }
              ]
            }
          ]
        }
      }
    }
    """.utf8)

    private struct FailingLoader: StorefrontDataLoading {
        func load(query: String, variables: [String: StorefrontVariable]) async throws -> Data {
            throw URLError(.notConnectedToInternet)
        }
    }
}
