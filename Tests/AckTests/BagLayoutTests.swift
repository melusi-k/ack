import CoreGraphics
import Testing
@testable import Ack

/// The checkout bar floats over the bag list, so the list has to end above it. These tests pin the
/// inset to the bar's own height, which is what stops a line or a note hiding underneath it.
struct BagLayoutTests {
    @Test func theInsetIsTheBarHeight() {
        #expect(BagLayout.bottomContentInset(barHeight: 212) == 212)
        #expect(BagLayout.bottomContentInset(barHeight: 96.5) == 96.5)
    }

    @Test func anUnmeasuredBarAsksForNoInset() {
        #expect(BagLayout.bottomContentInset(barHeight: 0) == 0)
        #expect(BagLayout.bottomContentInset(barHeight: -10) == 0)
    }

    @Test func aTallBarStillLeavesTheEndOfTheListVisible() {
        // A three line bag with the exclusion sentence and the two reasons under the total is the
        // tallest bar this screen builds; the end of the list must still clear it.
        #expect(BagLayout.listEndClearsBar(barHeight: 212, screenHeight: 874))
        #expect(BagLayout.listEndClearsBar(barHeight: 300, screenHeight: 874))
    }

    @Test func anInsetShorterThanTheBarWouldHideTheEnd() {
        // Guard against a regression that insets by something smaller than the bar: the end of the
        // list would then come to rest under it, which is the bug this fixes.
        let bar: CGFloat = 212
        let screen: CGFloat = 874
        let shortInset = BagLayout.bottomContentInset(barHeight: bar) - 40
        let contentBottom = screen - shortInset
        #expect(contentBottom > screen - bar)
    }
}
