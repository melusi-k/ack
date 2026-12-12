import SwiftUI

/// The product page: the store's own photography, its description, a size choice that respects
/// what the store can actually fulfil, and stock said in words.
struct ProductDetailView: View {
    let product: Product

    @Environment(ShopStore.self) private var shop
    @State private var selection: ProductSelection
    @State private var addedToBag = false

    init(product: Product) {
        self.product = product
        _selection = State(initialValue: ProductSelection(product: product))
    }

    var body: some View {
        ScrollViewReader { proxy in
            page
                .task { scrollForCapture(proxy) }
        }
    }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                imagery

                VStack(alignment: .leading, spacing: 8) {
                    Text(product.title)
                        .font(.title2.weight(.semibold))
                    HStack(spacing: 8) {
                        Text(Money.zar(product.price))
                            .font(.title3)
                        if let compareAtPrice = product.compareAtPrice {
                            Text(Money.zar(compareAtPrice))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .strikethrough()
                        }
                    }
                    Text(selection.stockSummary)
                        .font(.subheadline)
                        .foregroundStyle(selection.isSoldOut ? AckTheme.accent : Color.secondary)
                }
                .padding(.horizontal)

                if product.descriptionText.isEmpty == false {
                    Text(product.descriptionText)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                }

                if selection.requiresSize {
                    sizePicker
                }

                addSection
            }
            .padding(.vertical)
        }
        .navigationTitle(product.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                SaveHeartButton(product: product)
            }
        }
    }

    /// A hook for capturing the size row on CI: launched with `-captureScrollSizes`, the page
    /// scrolls to the size choice once it has drawn. Debug builds only, and with the argument
    /// absent nothing moves.
    private func scrollForCapture(_ proxy: ScrollViewProxy) {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-captureScrollSizes") else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            withAnimation { proxy.scrollTo("sizes", anchor: .top) }
        }
        #endif
    }

    /// The store's photography. While it loads, or if it never arrives, the page shows a plain
    /// panel for the product's department rather than a stand-in photograph.
    private var imagery: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(AckTheme.surface(for: product.collection))

            if let imageURL = product.imageURL {
                AsyncImage(url: imageURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                    case .failure:
                        noImageNote
                    case .empty:
                        ProgressView()
                    @unknown default:
                        noImageNote
                    }
                }
            } else {
                noImageNote
            }
        }
        .frame(maxWidth: .infinity)
        .aspectRatio(3.0 / 4.0, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal)
        .accessibilityHidden(true)
    }

    private var noImageNote: some View {
        Text("No image from the store")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    private var sizePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Size")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: 8)], spacing: 8) {
                ForEach(selection.sizes, id: \.self) { size in
                    sizeButton(size)
                }
            }

            if selection.unavailableSizes.isEmpty == false {
                Text("Unavailable: \(selection.unavailableSizes.joined(separator: ", "))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal)
        .id("sizes")
    }

    private func sizeButton(_ size: String) -> some View {
        let isAvailable = selection.unavailableSizes.contains(size) == false
        let isSelected = selection.selectedSize == size

        return Button {
            selection.select(size: size)
            addedToBag = false
        } label: {
            Text(size)
                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                .strikethrough(isAvailable == false)
                .foregroundStyle(isAvailable ? Color.primary : Color.secondary)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(isSelected ? AckTheme.accent.opacity(0.15) : Color(uiColor: .secondarySystemBackground))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(isSelected ? AckTheme.accent : Color.clear, lineWidth: 1.5)
                )
        }
        .buttonStyle(.plain)
        .disabled(isAvailable == false)
        .accessibilityLabel(isAvailable ? "Size \(size)" : "Size \(size), unavailable")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var addSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: addToBag) {
                Text(addedToBag ? "Added to bag" : "Add to bag")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(selection.canAddToBag == false)

            if selection.isSoldOut {
                Text("Every size is out of stock, so this product cannot be added to the bag.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else if selection.requiresSize, selection.selectedSize == nil {
                Text("Choose a size to add this product to the bag.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal)
    }

    private func addToBag() {
        guard selection.canAddToBag else { return }
        shop.add(product, size: selection.selectedSize ?? "One size")
        addedToBag = true
    }
}

#Preview {
    NavigationStack {
        ProductDetailView(product: Product.fixtureCatalogue[0])
            .environment(ShopStore())
    }
}
