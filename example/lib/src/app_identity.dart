import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// How the operating system identifies this build of the app.
///
/// BotFather asks for these values. Reading them from the installed app shows
/// the ones that count, whatever certificate signed it.
final class AppIdentity {
  const AppIdentity({
    this.appId,
    this.fingerprints = const [],
    this.teamId,
    this.isLinkVerified,
  });

  /// Asks the native side of the example: `MainActivity.kt` on Android,
  /// `AppDelegate.swift` on iOS, `MainFlutterWindow.swift` on macOS.
  static Future<AppIdentity> read({required String loginHost}) async {
    final hasNativeSide = switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS => !kIsWeb,
      _ => false,
    };
    if (!hasNativeSide) return const AppIdentity();
    try {
      final values = await _channel.invokeMapMethod<String, Object?>(
        'read',
        loginHost,
      );
      return AppIdentity(
        appId: values?['appId'] as String?,
        fingerprints: [...?(values?['fingerprints'] as List<Object?>?)?.cast()],
        // Xcode writes the prefix with a final dot.
        teamId: (values?['teamIdPrefix'] as String?)?.replaceAll('.', ''),
        isLinkVerified: values?['isLinkVerified'] as bool?,
      );
    } on MissingPluginException {
      return const AppIdentity(); // Widget tests have no native side.
    }
  }

  static const _channel = MethodChannel(
    'telegram_native_login_example/app_identity',
  );

  /// The package name on Android, the bundle ID on iOS and macOS.
  final String? appId;

  /// The SHA-256 fingerprints of the certificates that signed the app, on
  /// Android.
  final List<String> fingerprints;

  /// The Apple Team ID. Empty if the app is not signed.
  final String? teamId;

  /// Whether Android has verified that the login link belongs to this app.
  /// Null where the system does not tell.
  final bool? isLinkVerified;
}
