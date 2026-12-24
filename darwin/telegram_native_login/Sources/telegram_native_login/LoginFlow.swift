import AuthenticationServices

#if os(iOS)
  import UIKit
#else
  import AppKit
#endif

/// One login attempt, from the user's tap to the ID token.
@MainActor
final class LoginFlow {
  private let session: OAuthSession
  private let callbackScheme: String?
  private let redirect = PendingRedirect()

  init(request: LoginRequest) throws {
    session = try OAuthSession(request: request)
    callbackScheme = request.callbackScheme
  }

  /// Returns the ID token.
  ///
  /// The user authorizes the login in the Telegram app if possible, in a browser sheet otherwise.
  func run() async throws -> String {
    let redirectURL = try await authorize()
    let code = try session.authorizationCode(from: redirectURL)
    return try await session.exchange(code: code)
  }

  /// Offers a URL opened by the system. Returns whether the attempt was waiting for it.
  func handleRedirect(_ url: URL) -> Bool {
    guard session.isRedirect(url) else { return false }
    redirect.resolve(with: .success(url))
    return true
  }

  private func authorize() async throws -> URL {
    #if os(iOS)
      let redirectURL = try await authorizeInTelegram()
      if let redirectURL { return redirectURL }
      try Task.checkCancellation()
    #endif
    return try await authorizeInBrowser()
  }

  #if os(iOS)
    /// Returns nil if the app cannot be used for this login.
    private func authorizeInTelegram() async throws -> URL? {
      guard TelegramApp.mayBeInstalled else { return nil }
      guard let link = try await session.resolveTelegramLink() else { return nil }

      let returnObserver = ReturnObserver { [redirect] in
        redirect.resolve(with: .failure(LoginError.cancelled))
      }
      defer { returnObserver.stop() }
      guard await TelegramApp.open(link) else { return nil }
      return try await redirect.value()
    }
  #endif

  private func authorizeInBrowser() async throws -> URL {
    guard let window = Self.window else {
      throw LoginError(code: .presentationFailed, message: "The app has no window to log in from.")
    }
    let browser = BrowserSession(window: window)
    defer { browser.close() }
    try browser.start(
      url: session.webURL,
      redirectURI: session.redirectURI,
      callbackScheme: callbackScheme,
      redirect: redirect)
    return try await redirect.value()
  }

  private static var window: ASPresentationAnchor? {
    #if os(iOS)
      let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
      let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
      return scene?.keyWindow ?? scene?.windows.first
    #else
      let app = NSApplication.shared
      return app.keyWindow ?? app.mainWindow ?? app.windows.first { $0.isVisible }
    #endif
  }
}
