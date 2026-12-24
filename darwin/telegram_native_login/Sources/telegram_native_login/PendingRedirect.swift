import Foundation

/// The redirect that a login attempt is waiting for.
///
/// It can come from the browser session, or from the system when the Telegram app opens it. Only
/// the first outcome counts.
@MainActor
final class PendingRedirect {
  private var outcome: Result<URL, Error>?
  private var continuation: CheckedContinuation<URL, Error>?

  func resolve(with outcome: Result<URL, Error>) {
    guard self.outcome == nil else { return }
    self.outcome = outcome
    continuation?.resume(with: outcome)
    continuation = nil
  }

  /// Waits for the redirect. Must be called once.
  func value() async throws -> URL {
    try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { continuation in
        if let outcome {
          continuation.resume(with: outcome)
        } else {
          self.continuation = continuation
        }
      }
    } onCancel: {
      Task { @MainActor in self.resolve(with: .failure(CancellationError())) }
    }
  }
}
