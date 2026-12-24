package dev.telegram_native_login

import android.net.Uri
import java.util.concurrent.TimeUnit
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertNotEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.runBlocking
import okhttp3.mockwebserver.MockResponse
import okhttp3.mockwebserver.MockWebServer
import okhttp3.mockwebserver.SocketPolicy
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
internal class OAuthSessionTest {
    private val server = MockWebServer()

    // The example of RFC 7636, appendix B.
    private val codeVerifier = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
    private val codeChallenge = "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM"

    private fun session(nonce: String? = null) = OAuthSession(
        LoginRequest(
            clientId = "42",
            redirectUri = REDIRECT_URI,
            scopes = listOf("openid", "profile", "telegram:bot_access"),
            nonce = nonce,
        ),
        codeVerifier,
        Uri.parse(server.url("/").toString()),
    )

    @BeforeTest
    fun startServer() = server.start()

    @AfterTest
    fun stopServer() = server.shutdown()

    @Test
    fun `the code challenge follows RFC 7636`() {
        assertEquals(codeChallenge, OAuthSession.codeChallenge(codeVerifier))
    }

    @Test
    fun `every session has its own code verifier`() {
        val request = LoginRequest("42", REDIRECT_URI, listOf("openid"))
        val challenges = List(2) { OAuthSession(request).webUri.getQueryParameter("code_challenge") }
        assertNotEquals(challenges[0], challenges[1])
        assertEquals(43, challenges[0]?.length)
    }

    @Test
    fun `the web page receives the authorization request`() {
        val uri = session(nonce = "a+b&c").webUri
        assertEquals("/auth", uri.path)
        assertEquals(
            mapOf(
                "client_id" to "42",
                "response_type" to "code",
                "redirect_uri" to REDIRECT_URI,
                "scope" to "openid profile telegram:bot_access",
                "code_challenge" to codeChallenge,
                "code_challenge_method" to "S256",
                "nonce" to "a+b&c",
            ),
            uri.queryParameterNames.associateWith(uri::getQueryParameter),
        )
        assertNull(session().webUri.getQueryParameter("nonce"))
    }

    @Test
    fun `the Telegram link is resolved`() = runBlocking {
        server.enqueue(MockResponse().setBody("""{"url":"tg://oauth?token=1"}"""))
        assertEquals(Uri.parse("tg://oauth?token=1"), session().resolveTelegramLink())

        val url = server.takeRequest().requestUrl!!
        assertEquals("/crossapp", url.encodedPath)
        assertEquals("1", url.queryParameter("android_sdk"))
        assertEquals(codeChallenge, url.queryParameter("code_challenge"))
    }

    @Test
    fun `there is no Telegram link if Telegram refuses to give one`() = runBlocking {
        server.enqueue(MockResponse().setBody("""{"error":"Unsupported login flow"}"""))
        assertNull(session().resolveTelegramLink())

        server.enqueue(MockResponse().setResponseCode(500))
        assertNull(session().resolveTelegramLink())
    }

    @Test
    fun `resolving the Telegram link fails without connectivity`() {
        server.enqueue(MockResponse().setSocketPolicy(SocketPolicy.DISCONNECT_AT_START))
        assertFailure(LoginErrorCode.NETWORK) { session().resolveTelegramLink() }
    }

    @Test
    fun `the code is exchanged for an ID token`() = runBlocking {
        server.enqueue(MockResponse().setBody("""{"id_token":"a.b.c","token_type":"Bearer"}"""))
        assertEquals("a.b.c", session().exchange("co+de"))

        val request = server.takeRequest()
        assertEquals("POST", request.method)
        assertEquals("/token", request.path)
        assertEquals("application/x-www-form-urlencoded", request.getHeader("Content-Type"))
        val form = Uri.parse("?" + request.body.readUtf8())
        assertEquals(
            mapOf(
                "grant_type" to "authorization_code",
                "client_id" to "42",
                "code" to "co+de",
                "redirect_uri" to REDIRECT_URI,
                "code_verifier" to codeVerifier,
            ),
            form.queryParameterNames.associateWith(form::getQueryParameter),
        )
    }

    @Test
    fun `an OAuth error is a server failure even with HTTP 200`() {
        server.enqueue(MockResponse().setBody("""{"error":"invalid_grant"}"""))
        val failure = assertFailure(LoginErrorCode.SERVER) { session().exchange("code") }
        assertNull(failure.httpStatus)
        assertTrue("invalid_grant" in failure.message)
    }

    @Test
    fun `an HTTP error is a server failure`() {
        server.enqueue(MockResponse().setResponseCode(503).setBody("<html>"))
        val failure = assertFailure(LoginErrorCode.SERVER) { session().exchange("code") }
        assertEquals(503, failure.httpStatus)
    }

    @Test
    fun `an unexpected token response is invalid`() {
        for (body in listOf("", "[]", "{}", """{"id_token":null}""", """{"id_token":""}""")) {
            server.enqueue(MockResponse().setBody(body))
            assertFailure(LoginErrorCode.INVALID_RESPONSE) { session().exchange("code") }
        }
    }

    @Test
    fun `cancelling interrupts a request in progress`() = runBlocking {
        server.enqueue(MockResponse().setSocketPolicy(SocketPolicy.NO_RESPONSE))
        val exchange = async(Dispatchers.Default) { session().exchange("code") }
        server.takeRequest()

        val start = System.nanoTime()
        exchange.cancelAndJoin()
        assertTrue(exchange.isCancelled)
        // Much less than the timeout of the request.
        assertTrue(TimeUnit.NANOSECONDS.toSeconds(System.nanoTime() - start) < 5)
    }

    @Test
    fun `the code is read from the redirect`() {
        val redirect = Uri.parse("$REDIRECT_URI?code=a%2Bb&state=1")
        assertEquals("a+b", session().authorizationCode(redirect))
    }

    @Test
    fun `the errors of the redirect are reported`() {
        fun failure(code: LoginErrorCode, query: String) = assertFailure(code) {
            session().authorizationCode(Uri.parse(REDIRECT_URI + query))
        }
        failure(LoginErrorCode.ACCESS_DENIED, "?error=access_denied")
        failure(LoginErrorCode.INVALID_RESPONSE, "")
        failure(LoginErrorCode.INVALID_RESPONSE, "?code=")
        val failure = failure(LoginErrorCode.SERVER, "?error=server_error&error_description=Oops")
        assertTrue("Oops" in failure.message)
    }

    private fun assertFailure(code: LoginErrorCode, block: suspend () -> Unit): LoginException {
        val failure = assertFailsWith<LoginException> { runBlocking { block() } }
        assertEquals(code, failure.code)
        return failure
    }

    private companion object {
        const val REDIRECT_URI = "https://app42-login.tg.dev/tglogin"
    }
}
