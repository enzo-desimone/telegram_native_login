package dev.telegram_native_login

/** A login failure that is reported to Dart as a [LoginFailure]. */
internal class LoginException(
    val code: LoginErrorCode,
    override val message: String,
    val httpStatus: Long? = null,
    cause: Throwable? = null,
) : Exception(message, cause) {
    fun toFailure() = LoginFailure(code, message, httpStatus)
}
