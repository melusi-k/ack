import SwiftUI

/// The top of the home screen: the store's wordmark, the controls its header carries, and its
/// department menu.
///
/// The shapes are the site's. The leading control opens the shop drawer, which is the one thing the
/// header does beyond naming the shop; Search, Bag and Account are tab destinations and are not
/// repeated here.
///
/// The department menu comes from `ShopNavigation`, the site's own nav with the store's collection
/// handles, and it is the only department list in the app: there is no second list to fall out of
/// step with it. Each department opens the catalogue on that department's collection.
struct HomeHeaderView: View {
    @Environment(ShopNavigationModel.self) private var navigation
    var departments: [ShopDepartment] = ShopNavigation.departments

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                // The drawer opens the shop's departments and shops. Search, Bag and Account are
                // tab destinations, so the header does not repeat them as icons that do nothing.
                Button {
                    navigation.isDrawerPresented = true
                } label: {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 18, weight: .regular))
                        .foregroundStyle(BrandTokens.ColorRole.textPrimary)
                        .frame(width: 24, height: 24, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open the shop menu")

                Image("BrandLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 22)
                    .accessibilityLabel("Ackermans")

                Spacer(minLength: 12)
            }
            .font(.system(size: 18, weight: .regular))
            .foregroundStyle(BrandTokens.ColorRole.textPrimary)
            .padding(.horizontal)

            if departments.isEmpty == false {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 18) {
                        ForEach(departments) { department in
                            NavigationLink(value: ShopRoute.catalogue(handle: department.handle)) {
                                Text(department.title)
                                    .font(BrandTokens.Typography.label)
                                    .foregroundStyle(BrandTokens.ColorRole.textPrimary)
                                    .lineLimit(1)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(BrandTokens.ColorRole.surface)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(BrandTokens.ColorRole.border)
                .frame(height: 1)
        }
    }
}

#Preview {
    NavigationStack {
        HomeHeaderView()
            .environment(ShopNavigationModel())
    }
}
