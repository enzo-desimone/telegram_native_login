import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    // Tells the setup panel what to register in BotFather for this build.
    FlutterMethodChannel(
      name: "telegram_native_login_example/app_identity",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    ).setMethodCallHandler { call, result in
      guard call.method == "read" else { return result(FlutterMethodNotImplemented) }
      result([
        "appId": Bundle.main.bundleIdentifier,
        // "TEAMID1234.", which Xcode writes when it signs the app.
        "teamIdPrefix": Bundle.main.object(forInfoDictionaryKey: "AppIdentifierPrefix") as? String,
      ])
    }

    super.awakeFromNib()
  }
}
