import Foundation
import Testing
@testable import Ack

/// Guards the brand: the tokens must match `docs/BRAND.md`, the logo must stay in the
/// asset catalogue, and no view may write a colour literal instead of reading a token.
///
/// The checks read the source tree from the path this file was compiled at. The tests run
/// in a simulator on the machine that built them, so the checkout is readable. Every check
/// fails loudly when it cannot read the tree, so a moved directory cannot turn it green.
struct BrandTokenTests {

    /// `<checkout>/Tests/AckTests/BrandTokenTests.swift` -> `<checkout>`.
    private static var checkout: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()   // Tests/AckTests
            .deletingLastPathComponent()   // Tests
            .deletingLastPathComponent()   // <checkout>
    }

    // MARK: - The document and the tokens agree

    @Test func theDocumentedPaletteMatchesTheTokens() throws {
        let document = try String(
            contentsOf: Self.checkout.appending(path: "docs/BRAND.md"),
            encoding: .utf8
        )

        // Palette rows are the table lines that start with a token name in backticks.
        let documented = Set(
            document
                .split(separator: "\n")
                .filter { $0.hasPrefix("| `") }
                .compactMap { line in
                    line.split(separator: "|").dropFirst().first.map { $0.trimmingCharacters(in: .whitespaces) }
                }
                .compactMap { cell -> String? in
                    let hex = cell.trimmingCharacters(in: CharacterSet(charactersIn: "`"))
                    return hex.count == 7 && hex.hasPrefix("#") ? String(hex.dropFirst()).uppercased() : nil
                }
        )

        let inCode = Set(BrandTokens.documentedHexes.map { String(format: "%06X", $0.hex) })

        for token in BrandTokens.documentedHexes {
            let hex = String(format: "%06X", token.hex)
            #expect(documented.contains(hex), "docs/BRAND.md does not record \(token.name) as #\(hex).")
        }
        #expect(documented == inCode, "BRAND.md and BrandTokens disagree: only in the document \(documented.subtracting(inCode)), only in the code \(inCode.subtracting(documented)).")
    }

    // MARK: - The logo is still there

    @Test func theBrandAssetsAreInTheCatalogue() throws {
        let assets = Self.checkout.appending(path: "Sources/Ack/Assets.xcassets")
        let expected = [
            "BrandLogo.imageset/Contents.json",
            "BrandLogo.imageset/ack-wordmark.svg",
            "BrandMark.imageset/Contents.json",
            "BrandMark.imageset/ack-mark.svg",
            "BrandAppIcon.imageset/Contents.json",
            "BrandAppIcon.imageset/ack-app-icon-1024.png"
        ]
        for path in expected {
            let file = assets.appending(path: path)
            #expect(FileManager.default.fileExists(atPath: file.path(percentEncoded: false)), "Missing brand asset \(path).")
        }
    }

    // MARK: - The app follows the system appearance

    /// The pilot shipped pinned to light. The pin is gone and the app follows the system, so this
    /// fails if `UIUserInterfaceStyle` comes back to `project.yml`.
    @Test func theAppFollowsTheSystemAppearance() throws {
        let project = try String(
            contentsOf: Self.checkout.appending(path: "project.yml"),
            encoding: .utf8
        )
        #expect(
            project.contains("UIUserInterfaceStyle") == false,
            "project.yml pins UIUserInterfaceStyle again; the app follows the system appearance now."
        )
    }

    // MARK: - No view hard-codes a colour

    @Test func noViewHardCodesAColourLiteral() throws {
        let views = try viewSources()
        #expect(views.count >= 5, "Only \(views.count) view files were found; the scan is not looking at the app's views.")

        var offences: [String] = []
        for file in views {
            let source = try String(contentsOf: file, encoding: .utf8)
            for (index, line) in source.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
                let code = Self.code(of: String(line))
                if let literal = Self.colourLiteral(in: code) {
                    offences.append("\(file.lastPathComponent):\(index + 1): \(literal)")
                }
            }
        }

        #expect(
            offences.isEmpty,
            "Read BrandTokens instead of writing a colour literal:\n\(offences.joined(separator: "\n"))"
        )
    }

    /// Every Swift file under `Sources/Ack/Features`, plus the root `ContentView`.
    private func viewSources() throws -> [URL] {
        let features = Self.checkout.appending(path: "Sources/Ack/Features")
        let enumerator = FileManager.default.enumerator(
            at: features,
            includingPropertiesForKeys: nil
        )
        guard let enumerator else {
            Issue.record("Could not enumerate \(features.path(percentEncoded: false)).")
            return []
        }

        var files: [URL] = [Self.checkout.appending(path: "Sources/Ack/ContentView.swift")]
        for case let url as URL in enumerator where url.pathExtension == "swift" {
            files.append(url)
        }
        return files.filter { FileManager.default.fileExists(atPath: $0.path(percentEncoded: false)) }
    }

    /// A line with its trailing `//` comment removed, so a colour named in prose is not an offence.
    private static func code(of line: String) -> String {
        guard let comment = line.range(of: "//") else { return line }
        return String(line[line.startIndex..<comment.lowerBound])
    }

    /// The colour constructors that pin a value in code, rather than naming a token or a
    /// system colour. `Color.primary`, `.secondary` and `Color(uiColor:)` are not literals.
    private static func colourLiteral(in code: String) -> String? {
        let needles = [
            "Color(red:", "Color(white:", "Color(hue:",
            "UIColor(red:", "UIColor(white:", "UIColor(hue:",
            "#colorLiteral", "Color(hex:", "Color(rgb:", "Color(\"#",
            // A named literal is a literal: white and black do not follow the appearance, so a
            // placeholder written as one stayed white on a dark page. `Palette.onAccent` and the
            // `ColorRole` tokens are what a view should name instead.
            "Color.white", "Color.black", ".white,", ".black,"
        ]
        return needles.first { code.contains($0) }
    }
}
