import SwiftUI

struct ProductDetailView: View {
    let product: Product

    @Environment(ShopStore.self) private var shop
    @State private var selectedSize: String?
    @State private var addedToBag = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(AckTheme.surface(for: product.collection))
                    .aspectRatio(3.0 / 4.0, contentMode: .fit)
                    .overlay {
                        Text(String(product.title.prefix(1)))
                            .font(.system(size: 96, weight: .semibold, design: .rounded))
                            .foregroundStyle(AckTheme.accent.opacity(0.5))
                    }
                    .accessibilityHidden(true)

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
                    Text(product.isAvailable ? "In stock" : "Out of stock")
                        .font(.subheadline)
                        .foregroundStyle(product.isAvailable ? Color.secondary : AckTheme.accent)
                }
                .padding(.horizontal)

                if product.requiresSize {
                    sizePicker
                }

                Button(action: addToBag) {
                    Text(addedToBag ? "Added to bag" : "Add to bag")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!product.isAvailable || (product.requiresSize && selectedSize == nil))
                .padding(.horizontal)

                Text("Product photography, descriptions and live stock arrive with the storefront integration.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .navigationTitle(product.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var sizePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Size")
                .font(.headline)
            Picker("Size", selection: $selectedSize) {
                Text("Choose").tag(String?.none)
                ForEach(product.sizes, id: \.self) { size in
                    Text(size).tag(String?.some(size))
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(.horizontal)
    }

    private func addToBag() {
        shop.add(product, size: selectedSize ?? "One size")
        addedToBag = true
    }
}

#Preview {
    NavigationStack {
        ProductDetailView(product: Product.fixtureCatalogue[0])
            .environment(ShopStore())
    }
}
