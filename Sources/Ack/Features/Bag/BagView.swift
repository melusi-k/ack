import SwiftUI

struct BagView: View {
    @Environment(ShopStore.self) private var shop

    var body: some View {
        NavigationStack {
            Group {
                if shop.isBagEmpty {
                    ContentUnavailableView(
                        "Your bag is empty",
                        systemImage: "bag",
                        description: Text("Add something from the shop and it will show up here.")
                    )
                } else {
                    List {
                        Section {
                            ForEach(shop.bag) { line in
                                BagLineRow(line: line)
                            }
                            .onDelete(perform: delete)
                        }
                    }
                    .safeAreaInset(edge: .bottom) {
                        checkoutBar
                    }
                }
            }
            .navigationTitle("Bag")
        }
    }

    private var checkoutBar: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Total")
                    .font(.headline)
                Spacer()
                Text(Money.zar(shop.bagTotal))
                    .font(.headline)
            }
            Button("Checkout") {}
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .frame(maxWidth: .infinity)
                .disabled(true)
            Text("Checkout is not connected yet. It arrives with the storefront work in PRD-001.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .background(.bar)
    }

    private func delete(at offsets: IndexSet) {
        let ids = Set(offsets.map { shop.bag[$0].id })
        shop.remove(lineIDs: ids)
    }
}

private struct BagLineRow: View {
    let line: BagLine

    @Environment(ShopStore.self) private var shop

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(line.product.title)
                Text(line.size)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(Money.zar(line.lineTotal))
                    .font(.subheadline)
            }
            Spacer()
            Stepper(
                "Quantity",
                value: Binding(
                    get: { line.quantity },
                    set: { shop.setQuantity($0, for: line.id) }
                ),
                in: 0...9
            )
            .labelsHidden()
            .accessibilityLabel("Quantity for \(line.product.title), size \(line.size)")
        }
    }
}

#Preview {
    BagView()
        .environment(ShopStore())
}
