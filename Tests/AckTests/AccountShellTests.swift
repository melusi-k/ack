import Foundation
import Testing
@testable import Ack

/// Guards the Account shell: the rows the reference has, in its order, each saying why it is empty
/// rather than opening nothing.
struct AccountShellTests {
    @Test func theAccountRowsAreTheReferenceOnesInOrder() {
        #expect(AccountSummaryRow.allCases.map(\.title) == ["Orders", "Addresses", "Payment methods"])
    }

    @Test func everyAccountRowSaysWhyItIsEmpty() {
        for row in AccountSummaryRow.allCases {
            #expect(row.status.contains("Sign in"), "\(row.title) does not say why it is empty")
            #expect(row.symbol.isEmpty == false)
        }
    }
}
