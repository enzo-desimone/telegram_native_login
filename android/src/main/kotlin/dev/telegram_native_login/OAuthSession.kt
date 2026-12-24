package dev.telegram_native_login

import android.net.Uri
import android.util.Base64
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import java.security.SecureRandom
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.awaitCancellation
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONException
import org.json.JSONObject

/**
 * The OAuth 2.0 authorization code exchange of a single login attempt.
 *
 * Every attempt owns a fresh PKCE verifier that never leaves memory, so an authorization code that
 * is intercepted, or injected by another app, cannot be redeemed.
 */
internal class OAuthSession(
    private val request: LoginRequest,
    private val codeVerifier: String = generateCodeVerifier(),
    private val baseUrl: Uri = Uri.parse("https://oauth.telegram.org"),
) {
    val redirectUri: Uri = Uri.parse(request.redirectUri)

    /** The page that authorizes the login in a browser. */
    val webUri: Uri
        get() = authorizationUri("auth").build()

    /** Resolves the link that authorizes the login in the Telegram app, if Telegram offers one. */
    suspend fun resolveTelegramLink(): Uri? {
        val uri = authorizationUri("crossapp").appendQueryParameter("android_sdk", "1").build()
        return try {
            fetch(uri).string("url")?.let(Uri::parse)
        } catch (e: LoginException) {
            // Without connectivity the browser would fail too. Anything else only means that this
            // login cannot be completed in the app.
            if (e.code == LoginErrorCode.NETWORK) throw e else null
        }
    }

    /** Extracts the authorization code from the [redirect] sent by Telegram. */
    fun authorizationCode(redirect: Uri): String {
        redirect.getQueryParameter("error")?.let { error ->
            val description = redirect.getQueryParameter("error_description") ?: error
            throw if (error == "access_denied") {
                LoginException(LoginErrorCode.ACCESS_DENIED, description)
            } else {
                LoginException(LoginErrorCode.SERVER, "Telegram rejected the login: $description")
            }
        }
        return redirect.getQueryParameter("code")?.takeIf(String::isNotEmpty)
            ?: throw LoginException(
                LoginErrorCode.INVALID_RESPONSE,
                "The redirect does not contain an authorization code.",
            )
    }

    /** Exchanges an authorization [code] for an ID token. */
    suspend fun exchange(code: String): String {
        val form = Uri.Builder()
            .appendQueryParameter("grant_type", "authorization_code")
            .appendQueryParameter("client_id", request.clientId)
            .appendQueryParameter("code", code)
            .appendQueryParameter("redirect_uri", request.redirectUri)
            .appendQueryParameter("code_verifier", codeVerifier)
            .build()
            .encodedQuery
        return fetch(baseUrl.buildUpon().appendPath("token").build(), form).string("id_token")
            ?: throw LoginException(
                LoginErrorCode.INVALID_RESPONSE,
                "The token response does not contain an ID token.",
            )
    }

    private fun authorizationUri(endpoint: String): Uri.Builder =
        baseUrl.buildUpon()
            .appendPath(endpoint)
            .appendQueryParameter("client_id", request.clientId)
            .appendQueryParameter("response_type", "code")
            .appendQueryParameter("redirect_uri", request.redirectUri)
            .appendQueryParameter("scope", request.scopes.joinToString(" "))
            .appendQueryParameter("code_challenge", codeChallenge(codeVerifier))
            .appendQueryParameter("code_challenge_method", "S256")
            .apply { request.nonce?.let { appendQueryParameter("nonce", it) } }

    /** Sends a GET request, or a POST request if there is a [form], and returns the JSON response. */
    private suspend fun fetch(uri: Uri, form: String? = null): JSONObject =
        withContext(Dispatchers.IO) {
            val connection = URL(uri.toString()).openConnection() as HttpURLConnection
            // Blocking I/O ignores coroutine cancellation: closing the socket is what unblocks it.
            val disconnector = launch(start = CoroutineStart.UNDISPATCHED) {
                try {
                    awaitCancellation()
                } finally {
                    connection.disconnect()
                }
            }
            try {
                connection.connectTimeout = TIMEOUT_MS
                connection.readTimeout = TIMEOUT_MS
                connection.setRequestProperty("Accept", "application/json")
                if (form != null) {
                    connection.doOutput = true
                    connection.outputStream.use { it.write(form.toByteArray()) }
                }
                connection.readJson()
            } catch (e: IOException) {
                ensureActive()
                throw LoginException(
                    LoginErrorCode.NETWORK,
                    "Could not reach Telegram: ${e.message ?: e.javaClass.simpleName}",
                    cause = e,
                )
            } finally {
                disconnector.cancel()
            }
        }

    private fun HttpURLConnection.readJson(): JSONObject {
        val status = responseCode
        val body = (if (status < 400) inputStream else errorStream)
            ?.use { it.reader().readText() }
            .orEmpty()
        val json = try {
            JSONObject(body)
        } catch (_: JSONException) {
            null
        }

        // Telegram also reports OAuth errors, such as `invalid_grant`, with HTTP 200.
        val error = json?.string("error")
        return when {
            status != HttpURLConnection.HTTP_OK -> throw LoginException(
                LoginErrorCode.SERVER,
                "Telegram returned HTTP $status" + error?.let { ": $it" }.orEmpty(),
                httpStatus = status.toLong(),
            )
            error != null ->
                throw LoginException(LoginErrorCode.SERVER, "Telegram rejected the request: $error")
            else -> json ?: throw LoginException(
                LoginErrorCode.INVALID_RESPONSE,
                "Telegram returned a malformed response.",
            )
        }
    }

    companion object {
        private const val TIMEOUT_MS = 15_000
        private const val BASE64_URL = Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING

        private fun generateCodeVerifier(): String {
            val bytes = ByteArray(32).also(SecureRandom()::nextBytes)
            return Base64.encodeToString(bytes, BASE64_URL)
        }

        fun codeChallenge(codeVerifier: String): String {
            val digest = MessageDigest.getInstance("SHA-256").digest(codeVerifier.toByteArray())
            return Base64.encodeToString(digest, BASE64_URL)
        }

        /** Unlike [JSONObject.optString], returns null for missing, null and non-string values. */
        private fun JSONObject.string(key: String): String? =
            (opt(key) as? String)?.takeIf(String::isNotEmpty)
    }
}
