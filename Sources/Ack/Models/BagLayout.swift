import CoreGraphics

/// How the bag screen lays itself out around the checkout bar.
///
/// The bar floats over the list rather than taking part in its layout, so the list has to carry
/// the bar's height as a bottom content inset. Without it the end of the list, the capture notes
/// included, can come to rest underneath the bar where nobody can see it.
enum BagLayout {
    /// The bottom content inset the bag list needs for a bar of this height.
    ///
    /// Never negative: a bar that has not been measured yet asks for no inset, which is the
    /// behaviour the list had before this existed.
    static func bottomContentInset(barHeight: CGFloat) -> CGFloat {
        max(0, barHeight)
    }

    /// Whether the end of the list clears the top of the bar on a screen of this height.
    ///
    /// `contentBottom` is where the last thing in the list comes to rest with the list scrolled
    /// as far as it goes, which is the screen height less the inset.
    static func listEndClearsBar(barHeight: CGFloat, screenHeight: CGFloat) -> Bool {
        guard barHeight > 0, screenHeight > 0 else { return true }
        let contentBottom = screenHeight - bottomContentInset(barHeight: barHeight)
        return contentBottom <= screenHeight - barHeight
    }
}
