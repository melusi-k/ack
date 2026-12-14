#if DEBUG
import SwiftUI

/// The capture that answers for the whole pill row at once: every handle the row and its
/// subcategory row ask the store for, in the order they appear, each with what the store answered
/// for it. A handle that came back empty says "0 products" rather than being left out, so a zero is
/// visible on the screen instead of being summarised away. Debug builds only.
///
/// 63 lines do not fit one screen at this size, so the capture takes a second shot with
/// `-capturePillAuditEnd`, which opens the same list scrolled to its last line. Between them the two
/// shots carry every handle.
struct PillAuditView: View {
    let lines: [PillAuditLine]

    /// True when this launch is the second shot of the same list.
    private var startsAtTheEnd: Bool {
        ProcessInfo.processInfo.arguments.contains("-capturePillAuditEnd")
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pill audit: \(lines.count) handles, asked one at a time through the same call the grid uses")
                        .font(.caption.weight(.semibold))
                        .padding(.bottom, 4)
                        .id("pill-audit-header")

                    ForEach(lines) { line in
                        Text("\(line.title) · \(line.handle) · \(line.answer)")
                            .font(.caption2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id(line.handle)
                            .accessibilityIdentifier("pill-audit-\(line.handle)")
                    }
                }
                .padding(12)
            }
            .background(Color(uiColor: .systemBackground))
            .onAppear {
                guard startsAtTheEnd, let last = lines.last else { return }
                proxy.scrollTo(last.handle, anchor: .bottom)
            }
        }
    }
}
#endif
