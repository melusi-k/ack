import Foundation

/// What a product shelf says under its heading while it has no cards to draw.
///
/// A shelf that has heard nothing from the store yet says it is still getting the products; a shelf
/// the store answered with nothing says the shelf is empty, in the row's own words. The two are
/// separate states on purpose: a row that stays on the loading line after the store has answered
/// leaves the shopper waiting on nothing, with no way to tell it from a slow connection.
struct ShelfPlaceholder: Equatable {
    enum Kind: Equatable {
        /// The store has not answered yet.
        case loading
        /// The store answered, and there is nothing in this shelf.
        case empty(String)
        /// The store could not be asked.
        case failed
    }

    let kind: Kind

    init(hasLoaded: Bool, hasFailed: Bool, emptyMessage: String) {
        if hasFailed {
            kind = .failed
        } else if hasLoaded {
            kind = .empty(emptyMessage)
        } else {
            kind = .loading
        }
    }

    /// The sentence the row shows. One line, in the app's own voice, never a spinner.
    var text: String {
        switch kind {
        case .loading:
            return "Getting these products…"
        case .empty(let message):
            return message
        case .failed:
            return "These products could not be loaded."
        }
    }
}
