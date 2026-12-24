import Foundation
import Testing

@testable import telegram_native_login

private let redirectURI = "https://app42-login.tg.dev/tglogin"

/// Answers every request with a fixed response, in place of Telegram.
private final class StubProtocol: URLProtocol {
  nonisolated(unsafe) static var status = 200
  nonisolated(unsafe) static var body = ""
  nonisolated(unsafe) static var requests: [URLRequest] = []

  override class func canInit(with request: URLRequest) -> Bool { true }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
  override func stopLoading() {}

  override func startLoading() {
    Self.requests.append(request)
    let response = HTTPURLResponse(
      url: request.url!, statusCode: Self.status, httpVersion: nil, headerFields: nil)!
    client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
    client?.urlProtocol(self, didLoad: Data(Self.body.utf8))
    client?.urlProtocolDidFinishLoading(self)
  }
}

@Suite(.serialized)
struct OAuthSessionTests {
  // The example of RFC 7636, appendix B.
  private let codeVerifier = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
  private let codeChallenge = "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM"

  private func makeSession(nonce: String? = nil) throws -> OAuthSession {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [StubProtocol.self]
    return try OAuthSession(
      request: LoginRequest(
        clientId: "42", redirectUri: redirectURI, scopes: ["openid", "profile"],
        callbackScheme: nil, nonce: nonce),
      codeVerifier: codeVerifier,
      urlSession: URLSession(configuration: configuration))
  }

  private func respond(status: Int = 200, _ body: String) {
    StubProtocol.status = status
    StubProtocol.body = body
    StubProtocol.requests = []
  }

  private func hasCode(_ code: LoginErrorCode) -> (any Error) -> Bool {
    { ($0 as? LoginError)?.code == code }
  }

  @Test func codeChallengeFollowsRFC7636() {
    #expect(OAuthSession.codeChallenge(for: codeVerifier) == codeChallenge)
  }

  @Test func codeVerifiersAreUnique() {
    let verifier = OAuthSession.makeCodeVerifier()
    #expect(verifier.count == 43)
    #expect(verifier != OAuthSession.makeCodeVerifier())
  }

  @Test func webPageReceivesTheAuthorizationRequest() throws {
    let url = try makeSession(nonce: "a+b&c").webURL
    #expect(url.path == "/auth")
    #expect(url.absoluteString.contains("nonce=a%2Bb%26c"))
    let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
    let parameters = Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value) })
    #expect(
      parameters == [
        "client_id": "42",
        "response_type": "code",
        "redirect_uri": redirectURI,
        "scope": "openid profile",
        "code_challenge": codeChallenge,
        "code_challenge_method": "S256",
        "ios_sdk": "1",
        "nonce": "a+b&c",
      ])
  }

  @Test func telegramLinkIsResolvedIfAvailable() async throws {
    respond(#"{"url":"tg://oauth?token=1"}"#)
    #expect(try await makeSession().resolveTelegramLink() == URL(string: "tg://oauth?token=1"))
    #expect(StubProtocol.requests.first?.url?.path == "/crossapp")

    respond(#"{"error":"Unsupported login flow"}"#)
    #expect(try await makeSession().resolveTelegramLink() == nil)
  }

  @Test func codeIsExchangedForAnIDToken() async throws {
    respond(#"{"id_token":"a.b.c"}"#)
    #expect(try await makeSession().exchange(code: "code") == "a.b.c")
    #expect(StubProtocol.requests.first?.httpMethod == "POST")
    #expect(StubProtocol.requests.first?.url?.path == "/token")
  }

  @Test func rejectedExchangesAreServerFailures() async throws {
    let session = try makeSession()
    // Telegram reports OAuth errors with HTTP 200.
    respond(#"{"error":"invalid_grant"}"#)
    await #expect(performing: { try await session.exchange(code: "code") }, throws: hasCode(.server))

    respond(status: 503, "<html>")
    await #expect(performing: { try await session.exchange(code: "code") }, throws: hasCode(.server))
  }

  @Test func unexpectedTokenResponsesAreInvalid() async throws {
    let session = try makeSession()
    for body in ["", "[]", "{}", #"{"id_token":null}"#] {
      respond(body)
      await #expect(
        performing: { try await session.exchange(code: "code") }, throws: hasCode(.invalidResponse))
    }
  }

  @Test func onlyItsOwnRedirectIsRecognized() throws {
    let session = try makeSession()
    #expect(session.isRedirect(URL(string: redirectURI + "?code=1")!))
    #expect(session.isRedirect(URL(string: "https://APP42-login.tg.dev/tglogin/?code=1")!))
    #expect(!session.isRedirect(URL(string: "https://app42-login.tg.dev/other?code=1")!))
    #expect(!session.isRedirect(URL(string: "https://example.com/tglogin?code=1")!))
    #expect(!session.isRedirect(URL(string: "http://app42-login.tg.dev/tglogin?code=1")!))
  }

  @Test func redirectIsParsed() throws {
    let session = try makeSession()
    func code(_ query: String) throws -> String {
      try session.authorizationCode(from: URL(string: redirectURI + query)!)
    }
    #expect(try code("?code=a%2Bb&state=1") == "a+b")
    #expect(performing: { try code("?error=access_denied") }, throws: hasCode(.accessDenied))
    #expect(performing: { try code("?error=server_error") }, throws: hasCode(.server))
    #expect(performing: { try code("?code=") }, throws: hasCode(.invalidResponse))
    #expect(performing: { try code("") }, throws: hasCode(.invalidResponse))
  }
}

@MainActor
struct PendingRedirectTests {
  private let url = URL(string: redirectURI)!

  @Test func firstOutcomeWins() async throws {
    let redirect = PendingRedirect()
    redirect.resolve(with: .success(url))
    redirect.resolve(with: .failure(LoginError.cancelled))
    #expect(try await redirect.value() == url)
  }

  @Test func cancellingTheTaskEndsTheWait() async {
    let redirect = PendingRedirect()
    let task = Task { try await redirect.value() }
    await Task.yield()
    task.cancel()
    await #expect(throws: CancellationError.self) { try await task.value }
  }
}

@MainActor
struct PluginTests {
  @Test func withoutALoginThereIsNothingToDo() throws {
    let plugin = TelegramNativeLoginPlugin()
    #expect(try plugin.cancel() == false)
    #expect(try plugin.handleRedirect(url: redirectURI) == false)
  }
}
