import Foundation

/// What the bag's checkout button says to a screen reader.
///
/// A control that cannot start has to name the obstacle, not what happens once it is gone. The hint
/// used to be the handoff's own sentence ("signing in happens inside the store's checkout") even
/// while the button was off because a line had sold out, which reads to a VoiceOver shopper as the
/// app lying about what is in the way. When the button can start, the handoff's sentence is right.
enum CheckoutHint {
    static func text(
        canStart: Bool,
        bagIsEmpty: Bool,
        missingLines: Int,
        outOfStockLines: Int,
        connectedMessage: String
    ) -> String {
        if canStart { return connectedMessage }
        if bagIsEmpty { return "Your bag is empty, so there is nothing to check out." }
        if missingLines > 0 {
            let which = missingLines == 1 ? "One line is" : "\(missingLines) lines are"
            let them = missingLines == 1 ? "it is" : "they are"
            return "\(which) no longer in the shop, so checkout cannot start until \(them) removed."
        }
        if outOfStockLines > 0 {
            let which = outOfStockLines == 1 ? "One line is" : "\(outOfStockLines) lines are"
            let them = outOfStockLines == 1 ? "it is" : "they are"
            return "\(which) out of stock, so checkout cannot start until \(them) removed."
        }
        return "Checkout is not connected in this build."
    }
}
