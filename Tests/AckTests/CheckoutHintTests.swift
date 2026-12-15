import Foundation
import Testing
@testable import Ack

/// What the checkout button says to a screen reader.
///
/// A disabled control's hint has to name the obstacle. The regression these tests pin is the one that
/// shipped: the button was off because a line had sold out, and the hint still described signing in
/// inside the store's checkout, which is what happens once the button works.
struct CheckoutHintTests {

    private let connected = "Signing in happens inside the store's checkout."

    @Test func aButtonThatCanStartKeepsTheHandoffSentence() {
        let hint = CheckoutHint.text(
            canStart: true,
            bagIsEmpty: false,
            missingLines: 0,
            outOfStockLines: 0,
            connectedMessage: connected
        )
        #expect(hint == connected)
    }

    @Test func anEmptyBagSaysThereIsNothingToCheckOut() {
        let hint = CheckoutHint.text(
            canStart: false,
            bagIsEmpty: true,
            missingLines: 0,
            outOfStockLines: 0,
            connectedMessage: connected
        )
        #expect(hint == "Your bag is empty, so there is nothing to check out.")
    }

    @Test func aSoldOutLineIsNamedAsTheObstacle() {
        let hint = CheckoutHint.text(
            canStart: false,
            bagIsEmpty: false,
            missingLines: 0,
            outOfStockLines: 1,
            connectedMessage: connected
        )
        #expect(hint == "One line is out of stock, so checkout cannot start until it is removed.")
        #expect(hint.contains("sold") == false)
        #expect(hint.contains(connected) == false, "The hint still describes the connected state")
    }

    @Test func severalSoldOutLinesAreCounted() {
        let hint = CheckoutHint.text(
            canStart: false,
            bagIsEmpty: false,
            missingLines: 0,
            outOfStockLines: 2,
            connectedMessage: connected
        )
        #expect(hint == "2 lines are out of stock, so checkout cannot start until they are removed.")
    }

    @Test func aLineTheShopNoLongerHasIsNamedBeforeStock() {
        let hint = CheckoutHint.text(
            canStart: false,
            bagIsEmpty: false,
            missingLines: 1,
            outOfStockLines: 1,
            connectedMessage: connected
        )
        #expect(hint == "One line is no longer in the shop, so checkout cannot start until it is removed.")
    }

    @Test func aHandoffThatIsNotConnectedSaysSo() {
        let hint = CheckoutHint.text(
            canStart: false,
            bagIsEmpty: false,
            missingLines: 0,
            outOfStockLines: 0,
            connectedMessage: connected
        )
        #expect(hint == "Checkout is not connected in this build.")
    }
}
