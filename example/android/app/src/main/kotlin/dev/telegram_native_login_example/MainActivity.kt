package dev.telegram_native_login_example

import android.content.pm.PackageManager
import android.content.pm.Signature
import android.content.pm.verify.domain.DomainVerificationManager
import android.content.pm.verify.domain.DomainVerificationUserState
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "telegram_native_login_example/app_identity",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "read" -> result.success(
                    mapOf(
                        "appId" to packageName,
                        "fingerprints" to fingerprints(),
                        "isLinkVerified" to isLinkVerified(call.arguments as String),
                    ),
                )
                else -> result.notImplemented()
            }
        }
    }

    /** The SHA-256 fingerprints of the certificates that signed the installed app. */
    private fun fingerprints(): List<String> = signatures().map { signature ->
        MessageDigest.getInstance("SHA-256")
            .digest(signature.toByteArray())
            .joinToString(":") { "%02X".format(it) }
    }

    private fun signatures(): List<Signature> =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            packageManager
                .getPackageInfo(packageName, PackageManager.GET_SIGNING_CERTIFICATES)
                .signingInfo?.apkContentsSigners
        } else {
            @Suppress("DEPRECATION")
            packageManager
                .getPackageInfo(packageName, PackageManager.GET_SIGNATURES)
                .signatures
        }.orEmpty().toList()

    /** Whether Android has verified that [host] belongs to this app. Null if it cannot tell. */
    private fun isLinkVerified(host: String): Boolean? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return null
        val state = getSystemService(DomainVerificationManager::class.java)
            .getDomainVerificationUserState(packageName)
            ?.hostToStateMap
            ?.get(host)
        return state == DomainVerificationUserState.DOMAIN_STATE_VERIFIED
    }
}
