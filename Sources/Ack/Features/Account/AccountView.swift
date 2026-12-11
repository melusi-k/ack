import SwiftUI

struct AccountView: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label("Shopping as a guest", systemImage: "person.crop.circle")
                    Text("Customer accounts, sign-in and order history are part of the MVP and are not connected yet.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Orders") {
                    Text("No orders yet")
                        .foregroundStyle(.secondary)
                }

                Section("About") {
                    LabeledContent("Version", value: "0.1")
                    LabeledContent("Store", value: "ackermans.co.za")
                }
            }
            .navigationTitle("Account")
        }
    }
}

#Preview {
    AccountView()
}
