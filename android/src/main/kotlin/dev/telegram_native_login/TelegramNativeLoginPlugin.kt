package dev.telegram_native_login

import android.app.Activity
import android.net.Uri
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Job
import kotlinx.coroutines.async
import kotlinx.coroutines.supervisorScope

/** Exposes [LoginFlow] to Dart. */
class TelegramNativeLoginPlugin : FlutterPlugin, ActivityAware, TelegramLoginHostApi {
    private var activity: Activity? = null
    private var attempt: Job? = null

    override suspend fun signIn(request: LoginRequest): LoginOutcome = supervisorScope {
        // Dart allows one login at a time, but forgets about it on a hot restart.
        attempt?.cancel()

        val host = activity ?: return@supervisorScope LoginFailure(
            LoginErrorCode.PRESENTATION_FAILED,
            "The app has no activity in the foreground.",
        )
        val current = async { LoginFlow(host, OAuthSession(request)).run() }
        attempt = current
        try {
            LoginSuccess(current.await())
        } catch (e: LoginException) {
            e.toFailure()
        } catch (_: CancellationException) {
            LoginFailure(LoginErrorCode.CANCELLED, "The login was cancelled.")
        } finally {
            if (attempt === current) attempt = null
        }
    }

    override fun cancel(): Boolean {
        val current = attempt ?: return false
        current.cancel()
        return true
    }

    override fun handleRedirect(url: String): Boolean =
        PendingRedirect.deliver(Uri.parse(url)) != null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        TelegramLoginHostApi.setUp(binding.binaryMessenger, this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        TelegramLoginHostApi.setUp(binding.binaryMessenger, null)
        cancel()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()
}
