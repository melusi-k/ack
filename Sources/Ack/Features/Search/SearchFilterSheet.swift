import SwiftUI

/// The filter the Search tab offers: department, size, price band and stock. Every change applies
/// to the results behind the sheet straight away, so Done only closes it.
struct SearchFilterSheet: View {
    @Environment(ShopStore.self) private var shop
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Department") {
                    Picker("Department", selection: collectionBinding) {
                        Text("All").tag(String?.none)
                        ForEach(shop.collections) { collection in
                            Text(collection.title).tag(String?.some(collection.handle))
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section("Size") {
                    if shop.filterableSizes.isEmpty {
                        Text("Sizes appear once there are results to filter.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(shop.filterableSizes, id: \.self) { size in
                            Button {
                                toggle(size)
                            } label: {
                                HStack {
                                    Text(size)
                                        .foregroundStyle(Color.primary)
                                    Spacer()
                                    if shop.filter.sizes.contains(size) {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(AckTheme.accent)
                                    }
                                }
                            }
                            .accessibilityAddTraits(shop.filter.sizes.contains(size) ? .isSelected : [])
                        }
                    }
                }

                Section("Price") {
                    Picker("Price", selection: priceBinding) {
                        Text("Any price").tag(PriceBand?.none)
                        ForEach(PriceBand.allCases) { band in
                            Text(band.title).tag(PriceBand?.some(band))
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section {
                    Toggle("In stock only", isOn: availableBinding)
                } footer: {
                    Text("A size only matches a product when that size can be bought right now.")
                }
            }
            .navigationTitle("Filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Clear") {
                        shop.clearFilter()
                    }
                    .disabled(shop.filter.isEmpty)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func toggle(_ size: String) {
        if shop.filter.sizes.contains(size) {
            shop.filter.sizes.remove(size)
        } else {
            shop.filter.sizes.insert(size)
        }
    }

    private var collectionBinding: Binding<String?> {
        Binding(get: { shop.filter.collectionHandle }, set: { shop.filter.collectionHandle = $0 })
    }

    private var priceBinding: Binding<PriceBand?> {
        Binding(get: { shop.filter.priceBand }, set: { shop.filter.priceBand = $0 })
    }

    private var availableBinding: Binding<Bool> {
        Binding(get: { shop.filter.availableOnly }, set: { shop.filter.availableOnly = $0 })
    }
}

#Preview {
    SearchFilterSheet()
        .environment(ShopStore(client: FixtureStorefrontClient(), isSampleCatalogue: true))
}
