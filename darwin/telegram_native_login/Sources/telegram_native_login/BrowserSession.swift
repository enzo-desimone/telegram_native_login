import AuthenticationServices

/// Shows an authorization page in the system's secure browser sheet.
@MainActor
final class BrowserSession: NSObject, ASWebAuthenticationPresentationContextProviding {
  private let window: ASPresentationAnchor
  private var session: ASWebAuthenticationSession?

  init(window: ASPresentationAnchor) {
    self.window = window
  }

  /// Opens `url`. The sheet resolves `redirect` when it reaches `redirectURI`, or when the user
  /// closes it.
  ///
  /// - Parameter callbackScheme: The scheme to intercept, instead of `redirectURI`, on systems that
  ///   do not support HTTPS callbacks.
  func start(
    url: URL,
    redirectURI: URL,
    callbackScheme: String?,
    redirect: PendingRedirect
  ) throws {
    // The system does not promise to call it on the main thread.
    let completion: @Sendable (URL?, Error?) -> Void = { url, error in
      Task { @MainActor in
        redirect.resolve(with: Self.outcome(url: url, error: error))
      }
    }
    let session = try Self.makeSession(
      url: url, redirectURI: redirectURI, callbackScheme: callbackScheme, completion: completion)
    session.presentationContextProvider = self
    self.session = session
    guard session.start() else {
      throw LoginError(code: .presentationFailed, message: "The browser could not be shown.")
    }
  }

  /// Closes the sheet, if it is still open.
  func close() {
    session?.cancel()
    session = nil
  }

  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
    window
  }

  private static func makeSession(
    url: URL,
    redirectURI: URL,
    callbackScheme: String?,
    completion: @escaping (URL?, Error?) -> Void
  ) throws -> ASWebAuthenticationSession {
    guard redirectURI.scheme?.lowercased() == "https" else {
      return ASWebAuthenticationSession(
        url: url, callbackURLScheme: redirectURI.scheme, completionHandler: completion)
    }
    if #available(iOS 17.4, macOS 14.4, *) {
      return ASWebAuthenticationSession(
        url: url,
        callback: .https(
          host: redirectURI.host ?? "",
          path: redirectURI.path.isEmpty ? "/" : redirectURI.path),
        completionHandler: completion)
    }
    guard let callbackScheme else {
      throw LoginError(
        code: .invalidConfiguration,
        message: "HTTPS redirect URIs require iOS 17.4 or macOS 14.4 to log in with the browser. "
          + "Set callbackScheme to support earlier versions.")
    }
    return ASWebAuthenticationSession(
      url: url, callbackURLScheme: callbackScheme, completionHandler: completion)
  }

  private static func outcome(url: URL?, error: Error?) -> Result<URL, Error> {
    if let url {
      return .success(url)
    }
    if let error = error as? ASWebAuthenticationSessionError, error.code == .canceledLogin {
      // Also how the system reports a redirect URI that is not among the associated domains of the
      // app. In that case it gives a reason.
      let reason = (error as NSError).userInfo[NSLocalizedFailureReasonErrorKey] as? String
      if let reason {
        return .failure(LoginError(code: .invalidConfiguration, message: reason))
      }
      return .failure(LoginError.cancelled)
    }
    return .failure(
      LoginError(
        code: .presentationFailed,
        message: error?.localizedDescription ?? "The browser could not be shown."))
  }
}
