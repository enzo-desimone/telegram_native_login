#if os(iOS)
  import UIKit

  /// The Telegram app installed on the device.
  @MainActor
  enum TelegramApp {
    /// Whether it is worth asking Telegram for a link to its app.
    ///
    /// iOS only tells whether an app is installed to the apps that declare its scheme in
    /// `LSApplicationQueriesSchemes`. For the others the answer is unknown, hence `true`.
    static var mayBeInstalled: Bool {
      let schemes =
        Bundle.main.object(forInfoDictionaryKey: "LSApplicationQueriesSchemes") as? [String] ?? []
      return !schemes.contains("tg") || UIApplication.shared.canOpenURL(URL(string: "tg://")!)
    }

    /// Opens `link` in the app. Returns false if no app can open it.
    static func open(_ link: URL) async -> Bool {
      let isWebLink = link.scheme == "https"
      return await UIApplication.shared.open(link, options: [.universalLinksOnly: isWebLink])
    }
  }

  /// Calls a closure when the user comes back to the app after having left it.
  @MainActor
  final class ReturnObserver: NSObject {
    /// How long to wait for a redirect after the user is back, before assuming that they gave up.
    ///
    /// iOS normally delivers the redirect before activating the app. This only absorbs the cases in
    /// which it does not.
    private static let grace: UInt64 = 1_000_000_000

    private let onReturn: @MainActor () -> Void
    private var hasLeft = false
    private var isStopped = false

    init(onReturn: @escaping @MainActor () -> Void) {
      self.onReturn = onReturn
      super.init()
      let center = NotificationCenter.default
      center.addObserver(
        self, selector: #selector(didEnterBackground),
        name: UIApplication.didEnterBackgroundNotification, object: nil)
      center.addObserver(
        self, selector: #selector(didBecomeActive),
        name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    func stop() {
      isStopped = true
      NotificationCenter.default.removeObserver(self)
    }

    @objc private func didEnterBackground() {
      hasLeft = true
    }

    @objc private func didBecomeActive() {
      guard hasLeft else { return }
      Task {
        try? await Task.sleep(nanoseconds: Self.grace)
        if !isStopped { onReturn() }
      }
    }
  }
#endif
