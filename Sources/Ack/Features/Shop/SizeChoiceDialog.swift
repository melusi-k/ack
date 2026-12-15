import SwiftUI

/// The size choice quick add puts to the shopper, shown once above the grid.
///
/// It is a dialog rather than a row of chips because the product page already has a size picker, and
/// a shopper should not meet two different ones in one app. It draws its own surface: the system
/// action sheet is translucent, so the grid's words and photos read through the size rows and a
/// shopper has to squint through moving content to pick a size.
///
/// Every size the store lists is here, in the order a shopper reads them. A size the store cannot
/// sell is shown, said to be sold out, and not tappable: a size missing from the list says nothing
/// about why it is missing.
struct SizeChoiceDialog: View {
    let product: Product

    /// Called with the size the shopper picked.
    var onPick: (String) -> Void
    /// Called when the shopper backs out without picking.
    var onCancel: () -> Void

    private var choices: [QuickAdd.Choice] { QuickAdd.choices(for: product) }

    var body: some View {
        ZStack {
            BrandTokens.ColorRole.scrim
                .ignoresSafeArea()
                .onTapGesture(perform: onCancel)
                .accessibilityHidden(true)

            VStack(spacing: 0) {
                header
                Divider().overlay(BrandTokens.ColorRole.border)
                rows
                Divider().overlay(BrandTokens.ColorRole.border)
                cancelButton
            }
            .background(BrandTokens.ColorRole.surface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(BrandTokens.ColorRole.border, lineWidth: 1)
            )
            .padding(.horizontal, 32)
            .frame(maxWidth: 420)
        }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, onCancel)
    }

    private var header: some View {
        VStack(spacing: 6) {
            Text("Choose a size")
                .font(.headline)
                .foregroundStyle(BrandTokens.ColorRole.textPrimary)
            Text("\(product.title) comes in more than one size.")
                .font(.footnote)
                .foregroundStyle(BrandTokens.ColorRole.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    /// How tall the rows are: every row and the line under it, up to the height of a card that
    /// scrolls. A short list gets a short dialog rather than three sizes over an empty half.
    private var rowsHeight: CGFloat {
        min(CGFloat(choices.count) * 49 + 1, 360)
    }

    private var rows: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(choices) { choice in
                    row(choice)
                    if choice.id != choices.last?.id {
                        Divider()
                            .overlay(BrandTokens.ColorRole.border)
                            .padding(.leading, 20)
                    }
                }
            }
        }
        .frame(height: rowsHeight)
    }

    private func row(_ choice: QuickAdd.Choice) -> some View {
        Button {
            // A size the store cannot sell keeps its row and its contrast; the tap is ignored
            // here rather than the row being disabled, because a disabled row is dimmed until the
            // size stops reading.
            guard choice.isAvailable else { return }
            onPick(choice.size)
        } label: {
            HStack(spacing: 8) {
                Text(choice.size)
                    .font(BrandTokens.Typography.label)
                    .foregroundStyle(choice.isAvailable
                        ? BrandTokens.ColorRole.textPrimary
                        : BrandTokens.ColorRole.textSecondary)
                Spacer(minLength: 8)
                if choice.isAvailable == false {
                    Text("Sold out")
                        .font(BrandTokens.Typography.caption)
                        .foregroundStyle(BrandTokens.ColorRole.textSecondary)
                }
            }
            .padding(.horizontal, 20)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(choice.isAvailable ? "Size \(choice.size)" : "Size \(choice.size), sold out")
        .accessibilityHint(choice.isAvailable ? "" : "This size is sold out.")
    }

    private var cancelButton: some View {
        Button(action: onCancel) {
            Text("Cancel")
                .font(BrandTokens.Typography.label)
                .foregroundStyle(BrandTokens.ColorRole.accent)
                .frame(maxWidth: .infinity, minHeight: 50)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Cancel, keep browsing")
    }
}
