import Foundation

#if os(iOS)
  import Flutter
  import UIKit
#else
  import FlutterMacOS
#endif

/// Exposes `LoginFlow` to Dart. Flutter calls it on the main thread only.
public final class TelegramNativeLoginPlugin: NSObject, FlutterPlugin, TelegramLoginHostApi {
  private struct Attempt {
    let flow: LoginFlow
    let task: Task<String, Error>
  }

  private var attempt: Attempt?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let plugin = TelegramNativeLoginPlugin()
    #if os(iOS)
      TelegramLoginHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: plugin)
      registrar.addApplicationDelegate(plugin)
      registrar.addSceneDelegate(plugin)
    #else
      TelegramLoginHostApiSetup.setUp(binaryMessenger: registrar.messenger, api: plugin)
    #endif
  }

  @MainActor
  func signIn(request: LoginRequest) async throws -> LoginOutcome {
    // Dart allows one login at a time, but forgets about it on a hot restart.
    attempt?.task.cancel()
    do {
      let flow = try LoginFlow(request: request)
      let task = Task { try await flow.run() }
      attempt = Attempt(flow: flow, task: task)
      defer {
        if attempt?.flow === flow { attempt = nil }
      }
      let idToken = try await task.value
      return LoginSuccess(idToken: idToken)
    } catch let error as LoginError {
      return error.failure
    } catch is CancellationError {
      return LoginError.cancelled.failure
    } catch let error as URLError where error.code == .cancelled {
      return LoginError.cancelled.failure
    } catch {
      return LoginError(code: .unknown, message: error.localizedDescription).failure
    }
  }

  func cancel() throws -> Bool {
    guard let attempt else { return false }
    attempt.task.cancel()
    return true
  }

  func handleRedirect(url: String) throws -> Bool {
    URL(string: url).map(deliver) ?? false
  }

  /// Offers `url` to the attempt in progress. When it returns false, Flutter offers the URL to the
  /// other plugins and to the app.
  private func deliver(_ url: URL) -> Bool {
    guard let flow = attempt?.flow else { return false }
    return MainActor.assumeIsolated { flow.handleRedirect(url) }
  }

  // MARK: - Apps that still receive URLs through the application delegate

  #if os(iOS)
    public func application(
      _ application: UIApplication, open url: URL,
      options: [UIApplication.OpenURLOptionsKey: Any] = [:]
    ) -> Bool {
      deliver(url)
    }

    public func application(
      _ application: UIApplication, continue userActivity: NSUserActivity,
      restorationHandler: @escaping ([Any]) -> Void
    ) -> Bool {
      userActivity.webpageURL.map(deliver) ?? false
    }
  #endif
}

// MARK: - Apps that adopted the UIScene life cycle

#if os(iOS)
  extension TelegramNativeLoginPlugin: FlutterSceneLifeCycleDelegate {
    public func scene(
      _ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>
    ) -> Bool {
      URLContexts.contains { deliver($0.url) }
    }

    public func scene(_ scene: UIScene, continue userActivity: NSUserActivity) -> Bool {
      userActivity.webpageURL.map(deliver) ?? false
    }
  }
#endif
