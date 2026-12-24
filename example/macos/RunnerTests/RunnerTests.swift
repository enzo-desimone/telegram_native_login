import Testing

@testable import telegram_native_login

// The code is shared with iOS, whose tests cover it.
@MainActor
struct RunnerTests {
  @Test func withoutALoginThereIsNothingToDo() throws {
    let plugin = TelegramNativeLoginPlugin()
    #expect(try plugin.cancel() == false)
    #expect(try plugin.handleRedirect(url: "https://app42-login.tg.dev/tglogin") == false)
  }
}
