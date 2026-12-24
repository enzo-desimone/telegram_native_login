/// A login failure that is reported to Dart as a `LoginFailure`.
struct LoginError: Error, Equatable {
  let code: LoginErrorCode
  let message: String
  var httpStatus: Int64?

  static let cancelled = LoginError(code: .cancelled, message: "The user cancelled the login.")

  var failure: LoginFailure {
    LoginFailure(code: code, message: message, httpStatus: httpStatus)
  }
}
