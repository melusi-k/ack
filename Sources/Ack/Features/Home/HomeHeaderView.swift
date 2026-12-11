import SwiftUI

/// The top of the home screen: the store's wordmark, the controls its header carries, and its
/// department menu.
///
/// The shapes are the site's. The controls are not wired yet, so they are drawn as labels rather
/// than buttons: VoiceOver should not offer an action the app cannot take. Wiring search, account
/// and bag is the next piece of work, and the tab bar already carries Search, Bag and Account.
///
/// The department menu comes from `ShopNavigation`, the site's own nav with the store's collection
/// handles, and it is the only department list in the app: there is no second list to fall out of
/// step with it. Each department opens the catalogue on that department's collection.
struct HomeHeaderView: View {
    var departments: [ShopDepartment] = ShopNavigation.departments

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 20) {
                Image("BrandLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 22)
                    .accessibilityLabel("Ackermans")

                Spacer(minLength: 12)

                Image(systemName: "magnifyingglass")
                    .accessibilityLabel("Search")
                Image(systemName: "person")
                    .accessibilityLabel("Account")
                Image(systemName: "bag")
                    .accessibilityLabel("Bag")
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
    }
}
