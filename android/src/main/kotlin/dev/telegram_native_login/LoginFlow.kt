package dev.telegram_native_login

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import androidx.browser.customtabs.CustomTabsIntent

/** One login attempt, from the user's tap to the ID token. */
internal class LoginFlow(
    private val activity: Activity,
    private val session: OAuthSession,
) {
    /**
     * Returns the ID token, or throws a [LoginException].
     *
     * The user authorizes the login in the Telegram app if possible, in a browser tab otherwise.
     */
    suspend fun run(): String {
        val telegramLink = if (isTelegramInstalled()) session.resolveTelegramLink() else null
        val redirect = PendingRedirect.await(activity, session.redirectUri) {
            if (telegramLink == null || !openTelegram(telegramLink)) openBrowser(session.webUri)
        }
        return session.exchange(session.authorizationCode(redirect))
    }

    private fun isTelegramInstalled(): Boolean {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse("tg://resolve"))
        return activity.packageManager.resolveActivity(intent, 0) != null
    }

    private fun openTelegram(link: Uri): Boolean =
        try {
            activity.startActivity(Intent(Intent.ACTION_VIEW, link))
            true
        } catch (_: ActivityNotFoundException) {
            false
        }

    private fun openBrowser(uri: Uri) {
        try {
            CustomTabsIntent.Builder().setShowTitle(true).build().launchUrl(activity, uri)
        } catch (e: ActivityNotFoundException) {
            throw LoginException(
                LoginErrorCode.PRESENTATION_FAILED,
                "There is neither a Telegram app nor a browser to log in with.",
                cause = e,
            )
        }
    }
}
