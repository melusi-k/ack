import Foundation
import Testing
@testable import Ack

/// Guards the sizes the filter sheet offers: they come from the products on the screen, they keep the
/// standard adult list for a screen that has loaded nothing, and they are drawn in the order a shopper
/// reads sizes rather than the order the store happened to send them.
struct FilterSizeOptionsTests {
    private func product(
        id: String = "p",
        sizes: [String],
        variants: [ProductVariant] = []
    ) -> Product {
        Product(
            id: id,
            handle: id,
            title: "Product \(id)",
            collection: .kids,
            price: 129.99,
            sizes: sizes,
            variants: variants
        )
    }

    @Test func aSizeOnlyABabyProductCarriesIsOffered() {
        let options = FilterSizes.options(for: [product(sizes: ["3-6M", "6-9M"])])

        #expect(options.contains("3-6M"))
        #expect(options.contains("6-9M"))
    }

    @Test func theStandardSizesStayForAScreenThatHasLoadedNothing() {
        let options = FilterSizes.options(for: [])

        #expect(options == SizeOrder.sorted(FilterSizes.standard))
        #expect(options.contains("XS"))
    }

    @Test func aSizeThatOnlyArrivesAsAVariantIsStillOffered() {
        let variants = [ProductVariant(id: "v1", size: "7-8 YRS", isAvailable: true)]

        let options = FilterSizes.options(for: [product(sizes: [], variants: variants)])

        #expect(options.contains("7-8 YRS"))
    }

    @Test func kidsSizesAreOfferedInTheOrderAShopperReadsThem() {
        let products = [product(sizes: ["13-14 YRS", "7-8 YRS", "10-11 YRS"])]

        let numbered = FilterSizes.options(for: products).filter { $0.hasSuffix("YRS") }

        #expect(numbered == ["7-8 YRS", "10-11 YRS", "13-14 YRS"])
    }

    @Test func aSizeIsOfferedOnceWhenSeveralProductsCarryIt() {
        let products = [product(id: "a", sizes: ["M"]), product(id: "b", sizes: ["M"])]

        let options = FilterSizes.options(for: products)

        #expect(options.filter { $0 == "M" }.count == 1)
    }

    @Test func aChosenSizeStaysOfferedWhenTheResultsNoLongerCarryIt() {
        let options = FilterSizes.options(for: [product(sizes: ["M"])], including: ["3-6M"])

        #expect(options.contains("3-6M"))
    }

    @Test func aBlankSizeIsNotOffered() {
        let options = FilterSizes.options(for: [product(sizes: ["  ", ""])])

        #expect(options.contains("") == false)
        #expect(options.contains("  ") == false)
    }
}
