import SwiftUI

struct ActivityPresenter: UIViewControllerRepresentable {
    let items: [Any]
    @Binding var isPresented: Bool

    func makeUIViewController(context: Context) -> UIViewController {
        UIViewController()
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
        guard isPresented, uiViewController.presentedViewController == nil else { return }
        let actVC = UIActivityViewController(activityItems: items, applicationActivities: nil)
        actVC.completionWithItemsHandler = { _, _, _, _ in isPresented = false }
        actVC.popoverPresentationController?.sourceView = uiViewController.view
        uiViewController.present(actVC, animated: true)
    }
}
