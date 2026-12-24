package dev.telegram_native_login

import android.app.Activity
import android.content.Intent
import android.os.Bundle

/**
 * Receives the redirect that ends the authorization, hands it to the login in progress and brings
 * the app back to the foreground.
 *
 * Apps only have to declare the intent filter that matches their redirect URI. A dedicated activity
 * makes the login independent from the launch mode of the app's own activity, and keeps Flutter
 * from handling the redirect as a deep link.
 */
class TelegramLoginRedirectActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val host = intent.data?.let(PendingRedirect::deliver)
        val returnIntent = if (host != null) {
            // Goes back to the existing activity and closes the browser tab on top of it.
            Intent().setComponent(host).addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
        } else {
            packageManager.getLaunchIntentForPackage(packageName)
        }
        returnIntent?.let(::startActivity)
        finish()
    }
}
