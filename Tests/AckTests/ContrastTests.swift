import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Ack

/// The labels that sit on a raised chip or row have to read, not merely be present.
///
/// A sold-out size keeps its label, and the strike through it is the second signal rather than the
/// only one. That only works if the label itself meets the contrast guideline against the surface it
/// is drawn on, in both appearances. These tests resolve the tokens the way the view does and check
/// the ratio, so a palette change that dims the label fails here rather than in a screenshot.
@MainActor
struct ContrastTests {

    /// The WCAG contrast ratio, from the tokens resolved in one appearance.
    private func ratio(_ foreground: Color, _ background: Color, _ style: UIUserInterfaceStyle) -> Double {
        let traits = UITraitCollection(userInterfaceStyle: style)

        func luminance(_ color: Color) -> Double {
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            UIColor(color).resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            func channel(_ value: CGFloat) -> Double {
                let value = Double(value)
                return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * channel(red) + 0.7152 * channel(green) + 0.0722 * channel(blue)
        }

        let one = luminance(foreground)
        let other = luminance(background)
        return (max(one, other) + 0.05) / (min(one, other) + 0.05)
    }

    @Test func theSoldOutSizeLabelReadsOnItsChipInBothAppearances() {
        for style in [UIUserInterfaceStyle.light, .dark] {
            let measured = ratio(BrandTokens.ColorRole.textSecondary, BrandTokens.ColorRole.surfaceRaised, style)
            let appearance = style == .dark ? "dark" : "light"
            #expect(measured >= 4.5, "The sold-out size label is \(measured):1 on its chip in \(appearance).")
        }
    }

    @Test func theBodyCopyOnARaisedPanelReadsInBothAppearances() {
        for style in [UIUserInterfaceStyle.light, .dark] {
            let measured = ratio(BrandTokens.ColorRole.textSecondary, BrandTokens.ColorRole.surface, style)
            let appearance = style == .dark ? "dark" : "light"
            #expect(measured >= 4.5, "The secondary copy is \(measured):1 on the page in \(appearance).")
        }
    }
}
