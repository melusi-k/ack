import Testing
@testable import Ack

/// A shelf of products with nothing in it must say which nothing it is. These tests pin the rule the
/// home rows use, so a row the store has already answered can never sit on the loading line.
struct ShelfPlaceholderTests {
    private let emptyWords = "Nothing in this collection right now."

    @Test func aShelfTheStoreAnsweredWithNothingSaysItIsEmpty() {
        let shelf = ShelfPlaceholder(hasLoaded: true, hasFailed: false, emptyMessage: emptyWords)
        #expect(shelf.kind == .empty(emptyWords))
        #expect(shelf.text == emptyWords)
    }

    @Test func aShelfStillWaitingOnTheStoreSaysItIsGettingTheProducts() {
        let shelf = ShelfPlaceholder(hasLoaded: false, hasFailed: false, emptyMessage: emptyWords)
        #expect(shelf.kind == .loading)
        #expect(shelf.text == "Getting these products…")
    }

    @Test func aShelfThatCouldNotBeAskedSaysSoRatherThanClaimingToBeEmpty() {
        let shelf = ShelfPlaceholder(hasLoaded: true, hasFailed: true, emptyMessage: emptyWords)
        #expect(shelf.kind == .failed)
        #expect(shelf.text == "These products could not be loaded.")
    }

    @Test func theWaitingShelfAndTheEmptyShelfDoNotReadTheSame() {
        let waiting = ShelfPlaceholder(hasLoaded: false, hasFailed: false, emptyMessage: emptyWords)
        let empty = ShelfPlaceholder(hasLoaded: true, hasFailed: false, emptyMessage: emptyWords)
        #expect(waiting.kind != empty.kind)
        #expect(waiting.text != empty.text)
    }
}
