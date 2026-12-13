import Foundation

/// One piece of a product's description, at the break the store already put in it.
enum ProductDescriptionBlock: Hashable, Sendable {
    case heading(String)
    case paragraph(String)
    case bullet(String)

    /// The words, without the mark that says how they are drawn.
    var text: String {
        switch self {
        case .heading(let text), .paragraph(let text), .bullet(let text):
            return text
        }
    }
}

/// The store's description, read at its own breaks.
///
/// The store sends the description twice: as HTML (`descriptionHtml`), with the paragraphs, the
/// "Product Information" heading and the list it shows on its own product page, and as one flat
/// string (`description`), where every break is gone and a heading lands mid-sentence: "…throughout
/// the term.Product Information Durable leather upper…". Drawn as one run of text the flat field
/// reads as a typo, so the page draws the HTML where there is HTML, and the flat field otherwise.
///
/// Nothing here invents a break that is not in the source. HTML breaks where its own tags break. Flat
/// text breaks at its newlines, and where a full stop is followed straight away by a capital letter,
/// which is the flattened field's own tell that a break was lost.
enum ProductDescription {
    /// The blocks for one product: the HTML when the store sent any, the flat text otherwise.
    static func blocks(html: String?, text: String) -> [ProductDescriptionBlock] {
        if let html, html.contains("<"), html.contains(">") {
            let blocks = blocks(fromHTML: html)
            if blocks.isEmpty == false { return blocks }
        }
        return blocks(fromPlainText: text)
    }

    /// The blocks in an HTML description, in the order the store wrote them.
    static func blocks(fromHTML html: String) -> [ProductDescriptionBlock] {
        var blocks: [ProductDescriptionBlock] = []
        var buffer = ""
        var kind = Kind.paragraph
        var index = html.startIndex

        func flush() {
            let words = cleaned(buffer)
            buffer = ""
            guard words.isEmpty == false else { return }
            switch kind {
            case .paragraph: blocks.append(.paragraph(words))
            case .heading: blocks.append(.heading(words))
            case .bullet: blocks.append(.bullet(words))
            }
        }

        while index < html.endIndex {
            let character = html[index]

            if character == "<" {
                guard let close = html[index...].firstIndex(of: ">") else {
                    buffer.append(character)
                    index = html.index(after: index)
                    continue
                }
                let raw = html[html.index(after: index)..<close]
                let tag = Tag(raw)
                if tag.name == "br" {
                    // A hard break inside a paragraph ends the block rather than being lost.
                    flush()
                } else if let blockKind = Kind(tagName: tag.name) {
                    flush()
                    kind = tag.isClosing ? .paragraph : blockKind
                }
                index = html.index(after: close)
                continue
            }

            if character == "&", let entity = Entity.read(in: html, from: index) {
                buffer.append(entity.text)
                index = entity.end
                continue
            }

            buffer.append(character)
            index = html.index(after: index)
        }

        flush()
        return blocks
    }

    /// The blocks in a flat description: one per line, and one per sentence the flattening ran
    /// together.
    static func blocks(fromPlainText text: String) -> [ProductDescriptionBlock] {
        let normalised = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")

        var blocks: [ProductDescriptionBlock] = []
        for line in normalised.split(separator: "\n", omittingEmptySubsequences: true) {
            for piece in sentences(in: String(line)) {
                let words = cleaned(piece)
                guard words.isEmpty == false else { continue }
                blocks.append(.paragraph(words))
            }
        }
        return blocks
    }

    /// How a block is drawn. Only the tags the store's own descriptions use are read as breaks;
    /// everything else in the HTML (bold, links, spans) is formatting inside a block.
    private enum Kind {
        case paragraph
        case heading
        case bullet

        init?(tagName: String) {
            switch tagName {
            case "p", "div": self = .paragraph
            case "h1", "h2", "h3", "h4", "h5", "h6": self = .heading
            case "li": self = .bullet
            default: return nil
            }
        }
    }

    /// One tag: its name in lower case, and whether it closes.
    private struct Tag {
        let name: String
        let isClosing: Bool

        init(_ raw: Substring) {
            var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            isClosing = text.hasPrefix("/")
            if isClosing { text.removeFirst() }
            let name = text.prefix { $0.isLetter || $0.isNumber }
            self.name = name.lowercased()
        }
    }

    /// A character reference, read as the character it stands for so a description says "&" rather
    /// than "&amp;".
    private struct Entity {
        let text: String
        let end: String.Index

        static func read(in html: String, from start: String.Index) -> Entity? {
            guard let semicolon = html[start...].firstIndex(of: ";") else { return nil }
            let body = html[html.index(after: start)..<semicolon]
            guard body.isEmpty == false, body.count <= 10 else { return nil }

            let end = html.index(after: semicolon)
            if body.hasPrefix("#") {
                let digits = body.dropFirst()
                let value: UInt32?
                if digits.hasPrefix("x") || digits.hasPrefix("X") {
                    value = UInt32(digits.dropFirst(), radix: 16)
                } else {
                    value = UInt32(digits)
                }
                guard let value, let scalar = Unicode.Scalar(value) else { return nil }
                return Entity(text: String(Character(scalar)), end: end)
            }

            guard let text = named[String(body)] else { return nil }
            return Entity(text: text, end: end)
        }

        private static let named: [String: String] = [
            "amp": "&",
            "lt": "<",
            "gt": ">",
            "quot": "\"",
            "apos": "'",
            "nbsp": " ",
            "rsquo": "\u{2019}",
            "lsquo": "\u{2018}",
            "ldquo": "\u{201C}",
            "rdquo": "\u{201D}",
            "ndash": "\u{2013}",
            "mdash": "\u{2014}",
            "hellip": "\u{2026}"
        ]
    }

    /// The sentences in one line of flat text, split only where a full stop runs straight into a
    /// capital letter: text that already has its spaces is left as one piece, so a normal sentence is
    /// not chopped up.
    private static func sentences(in line: String) -> [String] {
        var pieces: [String] = []
        var current = ""
        let characters = Array(line)

        for (index, character) in characters.enumerated() {
            current.append(character)
            let next = index + 1 < characters.count ? characters[index + 1] : nil
            if character == ".", let next, next.isUppercase {
                pieces.append(current)
                current = ""
            }
        }

        if current.isEmpty == false { pieces.append(current) }
        return pieces
    }

    /// One block's words: every run of whitespace becomes a single space, and the ends are trimmed.
    private static func cleaned(_ text: String) -> String {
        text.split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
