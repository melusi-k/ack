import SwiftUI

/// The add control on a product card.
///
/// It sits beside the card's link rather than inside it, so adding a product never also opens the
/// product page. A product with a size choice opens the sizes that can be bought, one tap to pick;
/// a product with nothing to choose adds straight away. Nothing is offered for a product the store
/// has none of, because the card already says "Out of stock".
struct QuickAddControl: View {
    let product: Product

    @Environment(ShopStore.self) private var shop
    @State private var isChoosingSize = false
    @State private var didAdd = false

    private var quickAdd: QuickAdd { QuickAdd.forProduct(product) }

    var body: some View {
        switch quickAdd {
        case .unavailable:
            EmptyView()
        case let .addDirectly(size):
            addButton(action: { add(size: size) })
        case let .chooseSize(sizes):
            addButton(action: { isChoosingSize = true })
                .confirmationDialog(
                    "Choose a size",
                    isPresented: $isChoosingSize,
                    titleVisibility: .visible
                ) {
                    ForEach(sizes, id: \.self) { size in
                        Button(size) { add(size: size) }
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("\(product.title) comes in more than one size.")
                }
                .task { openSizeChoiceForCapture() }
        }
    }

    /// A hook for capturing the size choice on CI: launched with `-captureQuickAddSize`, the first
    /// card that has a size choice opens it, because a capture cannot tap the card. One card only,
    /// so the shot is a single sheet rather than a stack of them. Debug builds only, and with the
    /// argument absent nothing opens on its own.
    private func openSizeChoiceForCapture() {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-captureQuickAddSize") else { return }
        guard CaptureQuickAddSize.hasOpened == false else { return }
        CaptureQuickAddSize.hasOpened = true
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            isChoosingSize = true
        }
        #endif
    }

    private func addButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: didAdd ? "checkmark" : "plus")
                    .font(.caption.weight(.bold))
                Text(didAdd ? "Added" : "Add")
                    .font(.footnote.weight(.semibold))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(AckTheme.accent.opacity(didAdd ? 0.18 : 0.12), in: Capsule())
            .foregroundStyle(AckTheme.accent)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(didAdd ? "Added to bag" : "Add \(product.title) to bag")
    }

    private func add(size: String) {
        shop.add(product, size: size)
        withAnimation { didAdd = true }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            withAnimation { didAdd = false }
        }
    }
}

#if DEBUG
/// Shared by every card in a grid so only the first size choice opens during a capture.
@MainActor
enum CaptureQuickAddSize {
    static var hasOpened = false
}
#endif
