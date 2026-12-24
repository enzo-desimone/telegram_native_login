package dev.telegram_native_login

import android.app.Activity
import android.content.ComponentName
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.os.Looper
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.async
import okhttp3.mockwebserver.MockResponse
import okhttp3.mockwebserver.MockWebServer
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/** Runs whole logins against a local server that stands in for Telegram. */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
internal class LoginFlowTest {
    private val server = MockWebServer()
    private val host = Robolectric.buildActivity(Activity::class.java).setup().get()

    @BeforeTest
    fun startServer() = server.start()

    @AfterTest
    fun stopServer() = server.shutdown()

    @Test
    fun `without the Telegram app the login goes through the browser`() {
        server.enqueue(MockResponse().setBody("""{"id_token":"a.b.c"}"""))
        val login = startLogin()

        val opened = waitForStartedActivity()
        assertEquals("/auth", opened.data?.path)
        PendingRedirect.deliver(Uri.parse("$REDIRECT_URI?code=1"))
        assertEquals("a.b.c", waitFor(login))
        assertEquals("/token", server.takeRequest().path)
    }

    @Test
    fun `with the Telegram app the login goes through it`() {
        installTelegram()
        server.enqueue(MockResponse().setBody("""{"url":"tg://oauth?token=1"}"""))
        server.enqueue(MockResponse().setBody("""{"id_token":"a.b.c"}"""))
        val login = startLogin()

        assertEquals(Uri.parse("tg://oauth?token=1"), waitForStartedActivity().data)
        PendingRedirect.deliver(Uri.parse("$REDIRECT_URI?code=1"))
        assertEquals("a.b.c", waitFor(login))
    }

    @Test
    fun `if Telegram has no link for its app the login goes through the browser`() {
        installTelegram()
        server.enqueue(MockResponse().setBody("""{"error":"Unsupported login flow"}"""))
        val login = startLogin()

        assertEquals("/auth", waitForStartedActivity().data?.path)
        login.cancel()
    }

    private fun installTelegram() {
        val component = ComponentName("org.telegram.messenger", "LaunchActivity")
        val filter = IntentFilter(Intent.ACTION_VIEW).apply {
            addCategory(Intent.CATEGORY_DEFAULT)
            addDataScheme("tg")
        }
        shadowOf(host.packageManager).apply {
            addActivityIfNotPresent(component)
            addIntentFilterForActivity(component, filter)
        }
    }

    private fun startLogin(): Deferred<String> {
        val session = OAuthSession(
            LoginRequest("42", REDIRECT_URI, listOf("openid")),
            baseUrl = Uri.parse(server.url("/").toString()),
        )
        return CoroutineScope(Dispatchers.Main).async { LoginFlow(host, session).run() }
    }

    private fun waitForStartedActivity(): Intent {
        var intent: Intent? = null
        waitUntil {
            intent = shadowOf(host).nextStartedActivity
            intent != null
        }
        return intent!!
    }

    private fun waitFor(login: Deferred<String>): String {
        waitUntil { login.isCompleted }
        return login.getCompleted()
    }

    /** Runs the main looper, which the test itself occupies, until [condition] is met. */
    private fun waitUntil(condition: () -> Boolean) {
        val deadline = System.nanoTime() + 10_000_000_000
        while (true) {
            shadowOf(Looper.getMainLooper()).idle()
            if (condition()) return
            check(System.nanoTime() < deadline) { "Timed out" }
            Thread.sleep(10)
        }
    }

    private companion object {
        const val REDIRECT_URI = "https://app42-login.tg.dev/tglogin"
    }
}
