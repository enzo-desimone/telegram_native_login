import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // Tells the setup panel what to register in BotFather for this build.
    FlutterMethodChannel(
      name: "telegram_native_login_example/app_identity",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      guard call.method == "read" else { return result(FlutterMethodNotImplemented) }
      result([
        "appId": Bundle.main.bundleIdentifier,
        // "TEAMID1234.", which Xcode writes when it signs the app.
        "teamIdPrefix": Bundle.main.object(forInfoDictionaryKey: "AppIdentifierPrefix") as? String,
      ])
    }
  }
}
