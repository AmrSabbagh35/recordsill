import SwiftUI

/// Tells whether the window is on screen. The menu bar player keeps its views
/// while closed, and would otherwise go on drawing them.
struct WindowVisibility: NSViewRepresentable {
    @Binding var isVisible: Bool

    func makeNSView(context: Context) -> Watcher { Watcher { isVisible = $0 } }
    func updateNSView(_ view: Watcher, context: Context) {}

    final class Watcher: NSView {
        private let report: (Bool) -> Void
        private var observer: NSObjectProtocol?

        init(report: @escaping (Bool) -> Void) {
            self.report = report
            super.init(frame: .zero)
        }
        @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

        override func viewDidMoveToWindow() {
            observer.map(NotificationCenter.default.removeObserver)
            observer = nil
            guard let window else { return send(false) }
            observer = NotificationCenter.default.addObserver(
                forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: .main
            ) { [weak self, weak window] _ in
                MainActor.assumeIsolated { self?.send(window?.occlusionState.contains(.visible) == true) }
            }
            send(window.occlusionState.contains(.visible))
        }

        // Later, because this can arrive while SwiftUI is updating.
        private func send(_ visible: Bool) { DispatchQueue.main.async { [report] in report(visible) } }
        deinit { observer.map(NotificationCenter.default.removeObserver) }
    }
}
