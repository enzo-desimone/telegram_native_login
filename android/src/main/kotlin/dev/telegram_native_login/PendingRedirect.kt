package dev.telegram_native_login

import android.app.Activity
import android.app.Application
import android.content.ComponentName
import android.net.Uri
import android.os.Bundle
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.cancelChildren
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/**
 * The meeting point between a login that waits for Telegram to redirect back and the
 * [TelegramLoginRedirectActivity] that receives the redirect.
 *
 * It is process-wide because Android, not the plugin, creates the activity. Main thread only.
 */
internal object PendingRedirect {
    /**
     * How long to wait for a redirect after the user is back, before assuming that they gave up.
     *
     * Redirects are normally delivered first. This only absorbs the reordering that may happen when
     * the authorizing app closes itself while it opens the redirect.
     */
    private const val RETURN_GRACE_MS = 500L

    private class Waiter(
        val host: ComponentName,
        val redirectUri: Uri,
        val redirect: CompletableDeferred<Uri>,
    )

    private var waiter: Waiter? = null

    /**
     * Calls [open] to send the user away from [activity] and waits for them to be redirected to
     * [redirectUri].
     *
     * Fails with [LoginErrorCode.CANCELLED] if they come back without a redirect.
     */
    suspend fun await(activity: Activity, redirectUri: Uri, open: () -> Unit): Uri =
        coroutineScope {
            val redirect = CompletableDeferred<Uri>()
            val current = Waiter(activity.componentName, redirectUri, redirect)
            val returnObserver = ReturnObserver(activity.componentName) {
                launch {
                    delay(RETURN_GRACE_MS)
                    redirect.completeExceptionally(
                        LoginException(LoginErrorCode.CANCELLED, "The user cancelled the login."),
                    )
                }
            }
            val application = activity.application

            waiter = current
            application.registerActivityLifecycleCallbacks(returnObserver)
            try {
                open()
                redirect.await()
            } finally {
                application.unregisterActivityLifecycleCallbacks(returnObserver)
                if (waiter === current) waiter = null
                currentCoroutineContext().cancelChildren()
            }
        }

    /**
     * Offers [uri] to the login in progress.
     *
     * Returns the activity to go back to, or null if no login was waiting for this redirect.
     */
    fun deliver(uri: Uri): ComponentName? =
        waiter?.takeIf { uri.matches(it.redirectUri) && it.redirect.complete(uri) }?.host

    /** Whether this is [redirectUri] plus the response parameters. */
    private fun Uri.matches(redirectUri: Uri): Boolean =
        isHierarchical &&
            scheme.equals(redirectUri.scheme, ignoreCase = true) &&
            authority.equals(redirectUri.authority, ignoreCase = true) &&
            path.orEmpty().trimEnd('/') == redirectUri.path.orEmpty().trimEnd('/')
}

/** Calls [onReturn] when [host] is resumed after having been left. */
private class ReturnObserver(
    private val host: ComponentName,
    private val onReturn: () -> Unit,
) : Application.ActivityLifecycleCallbacks {
    private var hasLeft = false

    override fun onActivityPaused(activity: Activity) {
        if (activity.componentName == host) hasLeft = true
    }

    override fun onActivityResumed(activity: Activity) {
        if (hasLeft && activity.componentName == host) onReturn()
    }

    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) = Unit
    override fun onActivityStarted(activity: Activity) = Unit
    override fun onActivityStopped(activity: Activity) = Unit
    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) = Unit
    override fun onActivityDestroyed(activity: Activity) = Unit
}
