import SwiftUI

/// One entry from the storefront's own department menu.
struct Department: Identifiable, Hashable, Codable {
    let name: String
    let path: String

    var id: String { path }
}

/// The departments the site's header lists, read from the capture that ships with the app.
///
/// The names and paths are the site's own: they were read from the primary menu in its header,
/// not written here. `Sources/Ack/Resources/departments.json` records where they came from.
enum DepartmentDirectory {
    private struct Capture: Codable {
        let departments: [Department]
    }

    static func bundled(_ bundle: Bundle = .main) throws -> [Department] {
        guard let url = bundle.url(forResource: "departments", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let capture = try JSONDecoder().decode(Capture.self, from: Data(contentsOf: url))
        return capture.departments
    }
}

/// The top of the home screen: the store's wordmark, the controls its header carries, and its
/// department menu.
///
/// The shapes are the site's. The controls are not wired yet, so they are drawn as labels rather
/// than buttons: VoiceOver should not offer an action the app cannot take. Wiring search, account
/// and bag is the next piece of work, and the tab bar already carries Search, Bag and Account.
struct HomeHeaderView: View {
    let departments: [Department]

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
                            Text(department.name)
                                .font(BrandTokens.Typography.label)
                                .foregroundStyle(BrandTokens.ColorRole.textPrimary)
                                .lineLimit(1)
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
