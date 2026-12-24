import 'package:pigeon/pigeon.dart';

// The contract between Dart and the native (Kotlin and Swift) implementations.
//
// After editing this file, regenerate the bindings with:
//
//   dart run pigeon --input pigeons/messages.dart
@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'telegram_native_login',
    dartOut: 'lib/src/platform/host/messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/dev/telegram_native_login/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'dev.telegram_native_login'),
    swiftOut:
        'darwin/telegram_native_login/Sources/telegram_native_login/Messages.g.swift',
  ),
)
/// Why a native login attempt failed.
enum LoginErrorCode {
  cancelled,
  accessDenied,
  invalidConfiguration,
  presentationFailed,
  network,
  server,
  invalidResponse,
  unknown,
}

/// Everything the native side needs to run one login attempt.
class LoginRequest {
  LoginRequest({
    required this.clientId,
    required this.redirectUri,
    required this.scopes,
    this.callbackScheme,
    this.nonce,
  });

  String clientId;
  String redirectUri;
  List<String> scopes;

  /// Only used by Apple platforms that cannot intercept HTTPS callbacks.
  String? callbackScheme;
  String? nonce;
}

/// How a login attempt ended.
sealed class LoginOutcome {}

class LoginSuccess extends LoginOutcome {
  LoginSuccess(this.idToken);

  String idToken;
}

class LoginFailure extends LoginOutcome {
  LoginFailure(this.code, this.message, this.httpStatus);

  LoginErrorCode code;
  String message;
  int? httpStatus;
}

@HostApi()
abstract class TelegramLoginHostApi {
  /// Runs a login attempt, superseding the one in flight, if any.
  @async
  LoginOutcome signIn(LoginRequest request);

  /// Cancels the attempt in flight. Returns whether there was one.
  bool cancel();

  /// Offers a URL to the attempt in flight. Returns whether it was consumed.
  bool handleRedirect(String url);
}
