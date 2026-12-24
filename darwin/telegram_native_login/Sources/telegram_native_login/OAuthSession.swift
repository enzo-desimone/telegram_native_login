import CryptoKit
import Foundation

/// What Telegram answers when it rejects a request.
private struct ErrorResponse: Decodable {
  let error: String?
}

/// The OAuth 2.0 authorization code exchange of a single login attempt.
///
/// Every attempt owns a fresh PKCE verifier that never leaves memory, so an authorization code that
/// is intercepted, or injected by another app, cannot be redeemed.
struct OAuthSession {
  private static let baseURL = URL(string: "https://oauth.telegram.org")!

  let redirectURI: URL

  private let request: LoginRequest
  private let codeVerifier: String
  private let urlSession: URLSession

  init(
    request: LoginRequest,
    codeVerifier: String = OAuthSession.makeCodeVerifier(),
    urlSession: URLSession = .shared
  ) throws {
    guard let redirectURI = URL(string: request.redirectUri) else {
      throw LoginError(code: .invalidConfiguration, message: "The redirect URI is not valid.")
    }
    self.redirectURI = redirectURI
    self.request = request
    self.codeVerifier = codeVerifier
    self.urlSession = urlSession
  }

  // MARK: - Authorization

  /// The page that authorizes the login in a browser.
  var webURL: URL { authorizationURL(endpoint: "auth") }

  /// Resolves the link that authorizes the login in the Telegram app, if Telegram offers one.
  func resolveTelegramLink() async throws -> URL? {
    struct Response: Decodable {
      let url: String?
    }
    do {
      let response: Response = try await fetch(
        URLRequest(url: authorizationURL(endpoint: "crossapp")))
      return response.url.flatMap(URL.init(string:))
    } catch let error as LoginError where error.code != .network {
      // Without connectivity the browser would fail too. Anything else only means that this login
      // cannot be completed in the app.
      return nil
    }
  }

  /// Whether `url` is the redirect URI plus the response parameters.
  func isRedirect(_ url: URL) -> Bool {
    func normalizedPath(_ url: URL) -> Substring {
      url.path.hasSuffix("/") ? url.path.dropLast() : url.path[...]
    }
    return url.scheme?.lowercased() == redirectURI.scheme?.lowercased()
      && url.host?.lowercased() == redirectURI.host?.lowercased()
      && url.port == redirectURI.port
      && normalizedPath(url) == normalizedPath(redirectURI)
  }

  /// Extracts the authorization code from the redirect sent by Telegram.
  func authorizationCode(from redirect: URL) throws -> String {
    let items = URLComponents(url: redirect, resolvingAgainstBaseURL: false)?.queryItems ?? []
    func parameter(_ name: String) -> String? {
      items.first { $0.name == name }?.value.flatMap { $0.isEmpty ? nil : $0 }
    }

    if let error = parameter("error") {
      let description = parameter("error_description") ?? error
      throw error == "access_denied"
        ? LoginError(code: .accessDenied, message: description)
        : LoginError(code: .server, message: "Telegram rejected the login: \(description)")
    }
    guard let code = parameter("code") else {
      throw LoginError(
        code: .invalidResponse, message: "The redirect does not contain an authorization code.")
    }
    return code
  }

  private func authorizationURL(endpoint: String) -> URL {
    var parameters = [
      ("client_id", request.clientId),
      ("response_type", "code"),
      ("redirect_uri", request.redirectUri),
      ("scope", request.scopes.joined(separator: " ")),
      ("code_challenge", Self.codeChallenge(for: codeVerifier)),
      ("code_challenge_method", "S256"),
      ("ios_sdk", "1"),
    ]
    if let nonce = request.nonce {
      parameters.append(("nonce", nonce))
    }
    var components = URLComponents(
      url: Self.baseURL.appendingPathComponent(endpoint), resolvingAgainstBaseURL: false)!
    components.percentEncodedQuery = Self.formEncode(parameters)
    return components.url!
  }

  // MARK: - Token

  /// Exchanges an authorization code for an ID token.
  func exchange(code: String) async throws -> String {
    struct Response: Decodable {
      let id_token: String?
    }
    var tokenRequest = URLRequest(url: Self.baseURL.appendingPathComponent("token"))
    tokenRequest.httpMethod = "POST"
    tokenRequest.setValue(
      "application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
    tokenRequest.httpBody = Data(
      Self.formEncode([
        ("grant_type", "authorization_code"),
        ("client_id", request.clientId),
        ("code", code),
        ("redirect_uri", request.redirectUri),
        ("code_verifier", codeVerifier),
      ]).utf8)

    let response: Response = try await fetch(tokenRequest)
    guard let idToken = response.id_token, !idToken.isEmpty else {
      throw LoginError(
        code: .invalidResponse, message: "The token response does not contain an ID token.")
    }
    return idToken
  }

  // MARK: - Networking

  private func fetch<Response: Decodable>(_ request: URLRequest) async throws -> Response {
    var request = request
    request.timeoutInterval = 15
    request.setValue("application/json", forHTTPHeaderField: "Accept")

    let data: Data
    let response: URLResponse
    do {
      (data, response) = try await urlSession.data(for: request)
    } catch let error as URLError where error.code != .cancelled {
      throw LoginError(
        code: .network, message: "Could not reach Telegram: \(error.localizedDescription)")
    }

    // Telegram also reports OAuth errors, such as `invalid_grant`, with HTTP 200.
    let decoder = JSONDecoder()
    let error = (try? decoder.decode(ErrorResponse.self, from: data))?.error
    let status = (response as? HTTPURLResponse)?.statusCode ?? 0
    guard status == 200 else {
      throw LoginError(
        code: .server,
        message: "Telegram returned HTTP \(status)" + (error.map { ": \($0)" } ?? ""),
        httpStatus: Int64(status))
    }
    if let error {
      throw LoginError(code: .server, message: "Telegram rejected the request: \(error)")
    }
    do {
      return try decoder.decode(Response.self, from: data)
    } catch {
      throw LoginError(
        code: .invalidResponse, message: "Telegram returned a malformed response.")
    }
  }

  /// Percent-encodes everything that is not unreserved. `URLComponents` leaves `+` alone, which
  /// servers decode as a space.
  private static func formEncode(_ parameters: [(String, String)]) -> String {
    let unreserved = CharacterSet(
      charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
    return parameters.map { name, value in
      "\(name)=\(value.addingPercentEncoding(withAllowedCharacters: unreserved) ?? "")"
    }.joined(separator: "&")
  }

  // MARK: - PKCE

  static func codeChallenge(for codeVerifier: String) -> String {
    base64URLEncode(Data(SHA256.hash(data: Data(codeVerifier.utf8))))
  }

  static func makeCodeVerifier() -> String {
    // The system generator is cryptographically secure on Apple platforms.
    base64URLEncode(Data((0..<32).map { _ in UInt8.random(in: .min ... .max) }))
  }

  private static func base64URLEncode(_ data: Data) -> String {
    data.base64EncodedString()
      .replacingOccurrences(of: "+", with: "-")
      .replacingOccurrences(of: "/", with: "_")
      .replacingOccurrences(of: "=", with: "")
  }
}
