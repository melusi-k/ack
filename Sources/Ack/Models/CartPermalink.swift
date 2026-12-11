import Foundation

/// Turns the bag into the store's cart permalink.
///
/// The form is `<host>/cart/<variantId>:<quantity>`, one segment per line, comma separated for more
/// than one. Verified against the live store: the single-line and multi-line forms both create a
/// checkout, and a segment with a variant id the shop does not know answers 410 rather than being
/// dropped. So a line that cannot be addressed makes the whole link unbuildable; sending the rest
/// would silently under-order.
enum CartPermalink {
    /// The store the app sells from.
    static let storeHost = "www.ackermans.co.za"

    /// The numeric variant id inside a Storefront id, or the id itself when it is already numeric.
    static func numericVariantID(_ raw: String) -> String? {
        let candidate = raw.split(separator: "/").last.map(String.init) ?? raw
        guard candidate.isEmpty == false, candidate.allSatisfy(\.isNumber) else { return nil }
        return candidate
    }

    /// The permalink for these lines, or nil when any line cannot be sent.
    static func url(for lines: [BagLine], host: String = storeHost) -> URL? {
        guard lines.isEmpty == false else { return nil }

        var segments: [String] = []
        for line in lines {
            guard
                line.quantity > 0,
                let raw = line.variantID,
                let id = numericVariantID(raw)
            else {
                return nil
            }
            segments.append("\(id):\(line.quantity)")
        }

        return URL(string: "https://\(host)/cart/" + segments.joined(separator: ","))
    }
}
