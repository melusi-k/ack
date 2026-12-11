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
                        } header: {
                            Text(lineCountLabel)
                        } footer: {
                            if let notice = shop.bagNotice {
                                Text(notice.message)
                                    .foregroundStyle(.secondary)
                            }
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

    private var lineCountLabel: String {
        let lines = shop.bag.count
        let items = shop.bagCount
        let lineWord = lines == 1 ? "1 line" : "\(lines) lines"
        let itemWord = items == 1 ? "1 item" : "\(items) items"
        return "\(lineWord), \(itemWord)"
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
            if shop.outOfStockLines.isEmpty == false {
                Text(outOfStockMessage)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Button(shop.handoff.buttonTitle) {}
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .frame(maxWidth: .infinity)
                .disabled(shop.canStartCheckout == false)
                .accessibilityHint(shop.handoff.message)
            Text(shop.handoff.message)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .background(.bar)
    }

    private var outOfStockMessage: String {
        let count = shop.outOfStockLines.count
        let which = count == 1 ? "One line is" : "\(count) lines are"
        return "\(which) out of stock, so the bag cannot be handed to a checkout until \(count == 1 ? "it is" : "they are") removed."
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
                HStack(spacing: 6) {
                    Text(line.size)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if line.isOutOfStock {
                        // Words rather than colour: the brand accent is green, which would read as
                        // good news on a line that cannot be bought.
                        Label("Out of stock", systemImage: "exclamationmark.circle.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    } else if let limit = line.quantityLimit, limit > 0, limit <= 5 {
                        Text(limit == 1 ? "1 left" : "\(limit) left")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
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
                in: 0...quantityCeiling
            )
            .labelsHidden()
            .accessibilityLabel("Quantity for \(line.product.title), size \(line.size)")
        }
    }

    /// The stepper stops at the stock the store reported, or at nine when it reported nothing.
    private var quantityCeiling: Int {
        guard let limit = line.quantityLimit else { return 9 }
        return max(limit, 1)
    }
}

#Preview {
    BagView()
        .environment(ShopStore())
}
