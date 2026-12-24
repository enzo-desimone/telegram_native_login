package dev.telegram_native_login

import android.app.Activity
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ActivityController
import org.robolectric.annotation.Config

@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
internal class PendingRedirectTest {
    private lateinit var host: ActivityController<Activity>
    private val redirect = Uri.parse("$REDIRECT_URI?code=1")

    @BeforeTest
    fun setUp() {
        Dispatchers.setMain(StandardTestDispatcher())
        host = Robolectric.buildActivity(Activity::class.java).setup()
    }

    @AfterTest
    fun tearDown() = Dispatchers.resetMain()

    private fun TestScope.awaitRedirect(open: () -> Unit = {}): Deferred<Uri> =
        async(SupervisorJob(), CoroutineStart.UNDISPATCHED) {
            PendingRedirect.await(host.get(), Uri.parse(REDIRECT_URI), open)
        }

    @Test
    fun `the redirect reaches the login that waits for it, once`() = runTest {
        val login = awaitRedirect()
        assertEquals(host.get().componentName, PendingRedirect.deliver(redirect))
        assertNull(PendingRedirect.deliver(redirect))
        assertEquals(redirect, login.await())
        assertNull(PendingRedirect.deliver(redirect))
    }

    @Test
    fun `other links are ignored`() = runTest {
        val login = awaitRedirect()
        for (link in listOf(
            "https://example.com/tglogin?code=1",
            "https://app42-login.tg.dev/other?code=1",
            "http://app42-login.tg.dev/tglogin?code=1",
            "mailto:someone@example.com",
        )) {
            assertNull(PendingRedirect.deliver(Uri.parse(link)), link)
        }
        assertTrue(login.isActive)
        login.cancel()
    }

    @Test
    fun `a trailing slash and the case of the host do not matter`() = runTest {
        val login = awaitRedirect()
        PendingRedirect.deliver(Uri.parse("https://APP42-login.tg.dev/tglogin/?code=1"))
        assertEquals("1", login.await().getQueryParameter("code"))
    }

    @Test
    fun `coming back without a redirect cancels the login`() = runTest {
        val login = awaitRedirect()
        host.pause().resume()
        advanceTimeBy(400)
        assertTrue(login.isActive)
        advanceTimeBy(200)
        val failure = assertFailsWith<LoginException> { login.await() }
        assertEquals(LoginErrorCode.CANCELLED, failure.code)
    }

    @Test
    fun `a redirect that arrives right after coming back wins`() = runTest {
        val login = awaitRedirect()
        host.pause().resume()
        advanceTimeBy(100)
        PendingRedirect.deliver(redirect)
        assertEquals(redirect, login.await())
    }

    @Test
    fun `a cancelled login does not receive redirects`() = runTest {
        val login = awaitRedirect()
        login.cancel()
        runCurrent()
        assertNull(PendingRedirect.deliver(redirect))
    }

    @Test
    fun `failing to open anything ends the login`() = runTest {
        val login = awaitRedirect {
            throw LoginException(LoginErrorCode.PRESENTATION_FAILED, "No browser")
        }
        assertFailsWith<LoginException> { login.await() }
        assertNull(PendingRedirect.deliver(redirect))
    }

    @Test
    fun `the redirect activity goes back to the activity that started the login`() = runTest {
        val login = awaitRedirect()
        val activity = Robolectric
            .buildActivity(TelegramLoginRedirectActivity::class.java, Intent(null, redirect))
            .create()
            .get()

        assertTrue(activity.isFinishing)
        val next = shadowOf(activity).nextStartedActivity
        assertEquals(ComponentName(activity, Activity::class.java), next.component)
        assertTrue(next.flags and Intent.FLAG_ACTIVITY_CLEAR_TOP != 0)
        assertNull(next.data)
        assertEquals(redirect, login.await())
    }

    @Test
    fun `the redirect activity finishes even if no login is in progress`() {
        val activity = Robolectric
            .buildActivity(TelegramLoginRedirectActivity::class.java, Intent(null, redirect))
            .create()
            .get()
        assertTrue(activity.isFinishing)
    }

    private companion object {
        const val REDIRECT_URI = "https://app42-login.tg.dev/tglogin"
    }
}
