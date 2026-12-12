import SwiftUI

/// The home screen's department grid: five columns of tiles, each the store's own picture for that
/// department under the department's name.
///
/// The pictures are the collections' own images, read from the store when the grid appears. A
/// department whose collection has no picture keeps its tile and its name on the raised surface, so
/// the grid never shows a hole, and a store that cannot be reached leaves the same quiet tiles
/// rather than an error in the middle of the home screen.
struct DepartmentGrid: View {
    let client: any StorefrontClient
    var departments: [HomeDepartment] = HomeDepartments.tiles

    @State private var images: [String: URL] = [:]

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 8), count: HomeDepartments.columns)
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(departments) { department in
                NavigationLink(value: ShopRoute.catalogue(handle: department.handle)) {
                    tile(department)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal)
        .task { await loadImages() }
    }

    private func tile(_ department: HomeDepartment) -> some View {
        VStack(spacing: 6) {
            artwork(for: department)
                .frame(height: 74)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: BrandTokens.Radius.medium))

            Text(department.title)
                .font(BrandTokens.Typography.caption.weight(.medium))
                .foregroundStyle(BrandTokens.ColorRole.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(department.title)
    }

    @ViewBuilder
    private func artwork(for department: HomeDepartment) -> some View {
        if let url = images[department.handle] {
            AsyncImage(url: url) { phase in
                if case .success(let image) = phase {
                    image.resizable().scaledToFill()
                } else {
                    BrandTokens.ColorRole.surfaceRaised
                }
            }
        } else {
            BrandTokens.ColorRole.surfaceRaised
        }
    }

    private func loadImages() async {
        guard images.isEmpty else { return }
        guard let collections = try? await client.collections(first: 250) else { return }
        var found: [String: URL] = [:]
        for collection in collections {
            guard let url = collection.imageURL else { continue }
            found[collection.handle] = url
        }
        images = found
    }
}
