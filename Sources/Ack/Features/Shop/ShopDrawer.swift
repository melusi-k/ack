import SwiftUI

/// The shop's drawer: the departments the site lists, then the shops we curate. Two levels and no
/// deeper: the departments, and one department's subcategories. Every row opens the catalogue on
/// what it names and closes the drawer.
///
/// It is browse only. Services and the saved products live in the Account tab, so nothing here
/// pretends to be a setting.
struct ShopDrawer: View {
    /// Handed in rather than read from the environment: a sheet is presented in its own window, and
    /// an environment object that does not travel with it traps the moment the drawer draws.
    let navigation: ShopNavigationModel
    @Environment(\.dismiss) private var dismiss

    /// The department whose subcategories are on screen. Nil shows the departments.
    @State private var openDepartment: ShopDepartment?

    var body: some View {
        NavigationStack {
            List {
                if let department = openDepartment {
                    subcategories(of: department)
                } else {
                    departments
                    shops
                }
            }
            .listStyle(.plain)
            #if DEBUG
            // The capture workflow cannot scroll, and the five curated shops sit below the nine
            // departments. A second shot starts the list at its end so both are photographed.
            .defaultScrollAnchor(
                ProcessInfo.processInfo.arguments.contains("-captureDrawerBottom") ? .bottom : .top
            )
            #endif
            .navigationTitle(openDepartment?.title ?? "Shop")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private var departments: some View {
        Section {
            ForEach(ShopNavigation.departments) { department in
                Button {
                    openDepartment = department
                } label: {
                    HStack {
                        Text(department.title)
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .accessibilityHint("Shows the \(department.title) categories")
            }
        } header: {
            Text("Departments")
        }
    }

    /// The curated shops. Each row's hint is the rule in words, so what a shop is does not depend on
    /// knowing why someone chose it.
    private var shops: some View {
        Section {
            ForEach(ShopNavigation.shops) { shop in
                Button {
                    open(.shop(shop))
                } label: {
                    Text(shop.title)
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .accessibilityHint(shop.plainWords)
            }
        } header: {
            Text("Shops")
        }
    }

    private func subcategories(of department: ShopDepartment) -> some View {
        Section {
            Button {
                openDepartment = nil
            } label: {
                Label("Departments", systemImage: "chevron.left")
                    .foregroundStyle(.secondary)
            }
            .accessibilityHint("Goes back to the list of departments")

            Button {
                open(.catalogue(handle: department.handle))
            } label: {
                Text("All \(department.title)")
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }

            ForEach(department.subcategories) { subcategory in
                Button {
                    open(.catalogue(handle: subcategory.handle))
                } label: {
                    Text(subcategory.title)
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
            }
        }
    }

    private func open(_ route: ShopRoute) {
        navigation.open(route)
        dismiss()
    }
}
