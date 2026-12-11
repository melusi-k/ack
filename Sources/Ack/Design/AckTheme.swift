import SwiftUI

/// Colours used across the app. The accent is the Ackermans red from the store's wordmark.
enum AckTheme {
    static let accent = Color(red: 0.89, green: 0.05, blue: 0.19)

    /// A soft background for a product placeholder, chosen per collection so the grid reads as sections.
    static func surface(for collection: ProductCollection) -> Color {
        switch collection {
        case .womenswear:
            Color(red: 0.96, green: 0.90, blue: 0.91)
        case .menswear:
            Color(red: 0.88, green: 0.91, blue: 0.96)
        case .kids:
            Color(red: 0.93, green: 0.95, blue: 0.88)
        case .homeware:
            Color(red: 0.95, green: 0.93, blue: 0.88)
        case .other:
            Color(uiColor: .secondarySystemBackground)
        }
    }
}
