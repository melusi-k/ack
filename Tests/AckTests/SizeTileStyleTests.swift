import Foundation
import SwiftUI
import Testing
@testable import Ack

/// How a size the store cannot sell is drawn.
///
/// The strike-through is the default at the sizes the shop is normally read at. At an accessibility
/// text size it is dropped, because a line through a muted label at that size reads as damage rather
/// than as "sold out", and the words say it instead. These tests pin the rule, so a change that puts
/// the strike back at the largest size fails here rather than in a screenshot.
///
/// `.accessibility5` is DynamicTypeSize's name for the largest accessibility size, the one the capture
/// runs launch with as `accessibility-extra-extra-extra-large`; `accessibilityExtraExtraExtraLarge`
/// is the UIContentSizeCategory spelling and does not exist on DynamicTypeSize.
struct SizeTileStyleTests {

    @Test func aSoldOutSizeIsStruckThroughAtTheNormalSizes() {
        for size in [DynamicTypeSize.small, .large, .xxxLarge] {
            let name = String(describing: size)
            #expect(
                SizeTileStyle.strikesThrough(isAvailable: false, dynamicTypeSize: size),
                "A sold out size lost its strike at \(name)"
            )
            #expect(
                SizeTileStyle.saysSoldOut(isAvailable: false, dynamicTypeSize: size) == false,
                "A sold out size said 'Sold out' in words at \(name), where the strike already says it"
            )
        }
    }

    @Test func aSoldOutSizeSaysSoInWordsAtTheAccessibilitySizes() {
        for size in [DynamicTypeSize.accessibility1, .accessibility3, .accessibility5] {
            let name = String(describing: size)
            #expect(
                SizeTileStyle.strikesThrough(isAvailable: false, dynamicTypeSize: size) == false,
                "A sold out size kept its strike at \(name), where the strike reads as damage"
            )
            #expect(
                SizeTileStyle.saysSoldOut(isAvailable: false, dynamicTypeSize: size),
                "A sold out size said nothing in words at \(name)"
            )
        }
    }

    @Test func aSizeTheStoreCanSellIsNeverStruckOrCalledSoldOut() {
        for size in [DynamicTypeSize.large, .accessibility5] {
            #expect(SizeTileStyle.strikesThrough(isAvailable: true, dynamicTypeSize: size) == false)
            #expect(SizeTileStyle.saysSoldOut(isAvailable: true, dynamicTypeSize: size) == false)
        }
    }
}
