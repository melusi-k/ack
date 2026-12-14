import Foundation

/// The order sizes are shown in, which is not always the order the store sends them in.
///
/// The store returns a product's sizes in the order its variants were created, so a run of kids'
/// sizes can arrive as 7-8, 13-14, 14-15, 9-10, 8-9, 12-13, 11-12, 10-11. A shopper looking for one
/// size should not have to read the whole row to find it, so sizes are put in a readable order
/// before they are drawn:
///
/// - a size that starts with a number sorts by that number, so 7-8 comes before 10-11 and 10-11
///   before 13-14;
/// - a letter size sorts XS, S, M, L, XL, XXL, XXXL, with the other spellings of the same size
///   (`2XS`, `2XL`, `3XL`) ranked where they belong;
/// - anything else keeps the store's own order and comes after the sizes this rule understands.
///
/// Two sizes that rank the same keep the store's order, so the rule never shuffles sizes it cannot
/// read into an order of its own.
enum SizeOrder {
    /// The sizes in the order a shopper reads them.
    static func sorted(_ sizes: [String]) -> [String] {
        sizes.enumerated()
            .sorted { left, right in
                let a = rank(left.element)
                let b = rank(right.element)
                if a.group != b.group { return a.group < b.group }
                if a.value != b.value { return a.value < b.value }
                return left.offset < right.offset
            }
            .map(\.element)
    }

    /// Where a size sits in the order: a group, then a value within that group.
    private struct Rank {
        let group: Int
        let value: Int
    }

    private enum Group {
        /// A size that starts with a number: 7-8 YRS, 10, 2T.
        static let numbered = 0
        /// A letter size: XS to XXXL.
        static let lettered = 1
        /// Anything else: "One size", or a size this app has not met before.
        static let other = 2
    }

    private static func rank(_ size: String) -> Rank {
        let text = size.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let normalised = aliases[text] ?? text

        if let number = leadingNumber(in: normalised) {
            return Rank(group: Group.numbered, value: number)
        }
        if let index = letterOrder.firstIndex(of: normalised) {
            return Rank(group: Group.lettered, value: index)
        }
        return Rank(group: Group.other, value: 0)
    }

    /// The number a size starts with, so "7-8 YRS" ranks as 7 and "10-11 YRS" as 10. A size that
    /// does not start with a digit has none.
    private static func leadingNumber(in text: String) -> Int? {
        let digits = text.prefix { $0.isNumber }
        guard digits.isEmpty == false else { return nil }
        return Int(digits)
    }

    /// The same size written two ways, so both spellings rank together rather than one landing at
    /// the end of the row.
    private static let aliases = [
        "2XS": "XXS",
        "2XL": "XXL",
        "3XL": "XXXL",
        "4XL": "XXXXL",
        "5XL": "XXXXXL"
    ]

    /// Letter sizes, smallest first. The long spellings are here because a store may send either.
    private static let letterOrder = [
        "XXS", "XS", "S", "SMALL", "M", "MEDIUM", "L", "LARGE",
        "XL", "XXL", "XXXL", "XXXXL", "XXXXXL"
    ]
}
