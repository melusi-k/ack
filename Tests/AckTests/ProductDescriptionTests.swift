import Foundation
import Testing
@testable import Ack

/// The store's description, read at its own breaks: the HTML the store sends, the flattened field it
/// also sends, and the case where there is nothing to read at all.
struct ProductDescriptionTests {
    /// The store's own shape, taken from a live product: a paragraph, a heading and a list.
    private let liveHTML = """
    <p>Step into confidence with these timeless black lace-up shoes designed to keep you looking sharp for school. The sturdy construction ensures reliable performance throughout the school day.</p>
    <h5><strong>Product Information</strong></h5>
    <ul>
    <li>Durable black synthetic upper for long-lasting wear</li>
    <li>Sturdy lace-up design for a secure and adjustable fit</li>
    <li>Comfortable interior lining for all-day support</li>
    </ul>
    """

    @Test func readsTheHTMLBreaksInOrder() {
        let blocks = ProductDescription.blocks(fromHTML: liveHTML)

        #expect(blocks.count == 5)
        guard blocks.isEmpty == false, case .paragraph(let intro) = blocks[0] else {
            Issue.record("The first block should be the opening paragraph")
            return
        }
        #expect(intro.hasPrefix("Step into confidence"))
        #expect(blocks[1] == .heading("Product Information"))
        #expect(blocks[2] == .bullet("Durable black synthetic upper for long-lasting wear"))
        #expect(blocks[3] == .bullet("Sturdy lace-up design for a secure and adjustable fit"))
        #expect(blocks[4] == .bullet("Comfortable interior lining for all-day support"))
    }

    /// The defect this replaces: the flat field runs a heading and a list together, so
    /// "throughout the term.Product Information Durable leather upper" reads as a typo.
    @Test func breaksTheFlatFieldWhereItsFullStopRunsIntoACapital() {
        let flat = "Pair these versatile shoes with any school uniform for a polished, reliable look that lasts throughout the term.Product Information Durable leather upper for long-lasting wear"

        let blocks = ProductDescription.blocks(fromPlainText: flat)

        #expect(blocks.count == 2)
        #expect(blocks[0].text.hasSuffix("throughout the term."))
        #expect(blocks[1].text.hasPrefix("Product Information Durable leather upper"))
    }

    /// Text that already has its spaces is not chopped into one block per sentence.
    @Test func keepsAnOrdinarySentenceWhole() {
        let flat = "A soft jersey wrap dress. It falls to the knee and washes well."

        let blocks = ProductDescription.blocks(fromPlainText: flat)

        #expect(blocks.count == 1)
        #expect(blocks[0].text == flat)
    }

    @Test func breaksTheFlatFieldAtItsNewlines() {
        let flat = "Product Information\nDurable leather upper\nSturdy sole"

        let blocks = ProductDescription.blocks(fromPlainText: flat)

        #expect(blocks == [.paragraph("Product Information"), .paragraph("Durable leather upper"), .paragraph("Sturdy sole")])
    }

    @Test func decodesEntitiesAndCollapsesWhitespace() {
        let html = "<p>Cotton &amp; elastane&#44;  a   soft\n blend &lt;3</p>"

        let blocks = ProductDescription.blocks(fromHTML: html)

        #expect(blocks == [.paragraph("Cotton & elastane, a soft blend <3")])
    }

    /// A hard break inside a paragraph ends the block rather than being lost.
    @Test func treatsABreakAsABlockEnd() {
        let html = "<p>Wash at 30.<br>Do not tumble dry.</p>"

        let blocks = ProductDescription.blocks(fromHTML: html)

        #expect(blocks == [.paragraph("Wash at 30."), .paragraph("Do not tumble dry.")])
    }

    /// Bold, links and spans are formatting inside a block, not breaks of their own.
    @Test func ignoresInlineFormatting() {
        let html = "<p>Made from <strong>soft</strong> <a href=\"https://example.invalid\">cotton</a>.</p>"

        let blocks = ProductDescription.blocks(fromHTML: html)

        #expect(blocks == [.paragraph("Made from soft cotton.")])
    }

    @Test func prefersTheHTMLOverTheFlatField() {
        let blocks = ProductDescription.blocks(html: liveHTML, text: "flattened words")

        #expect(blocks.first?.text.hasPrefix("Step into confidence") == true)
        #expect(blocks.contains(.heading("Product Information")))
    }

    @Test func fallsBackToTheFlatFieldWhenThereIsNoHTML() {
        let blocks = ProductDescription.blocks(html: nil, text: "A soft jersey wrap dress.")

        #expect(blocks == [.paragraph("A soft jersey wrap dress.")])
    }

    @Test func givesNothingForAnEmptyDescription() {
        #expect(ProductDescription.blocks(html: nil, text: "").isEmpty)
        #expect(ProductDescription.blocks(html: "", text: "").isEmpty)
        #expect(ProductDescription.blocks(html: "<p>   </p>", text: "").isEmpty)
    }
}
