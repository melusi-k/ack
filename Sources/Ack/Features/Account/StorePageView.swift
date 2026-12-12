import SafariServices
import SwiftUI

/// One of the store's pages, opened inside the app.
///
/// It is Safari's own view, not a web view of our own: the shopper gets the address bar, so the page
/// they are on is never a mystery, and a Done button back to where they were. The rows that open it
/// say it is the store's website, and this keeps that promise visible rather than hiding the web
/// behind an app-shaped screen.
struct StorePageView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let configuration = SFSafariViewController.Configuration()
        configuration.entersReaderIfAvailable = false
        let controller = SFSafariViewController(url: url, configuration: configuration)
        controller.preferredControlTintColor = UIColor(AckTheme.accent)
        controller.dismissButtonStyle = .done
        return controller
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
