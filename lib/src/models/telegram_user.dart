import 'dart:convert';

import 'telegram_login_scope.dart';

/// The Telegram user described by an ID token.
///
/// What is available depends on the requested scopes, and on what the user has
/// set in their profile.
final class TelegramUser {
  /// Creates a user. Useful to fake a login in tests.
  const TelegramUser({
    required this.subject,
    this.id,
    this.name,
    this.givenName,
    this.familyName,
    this.username,
    this.photoUrl,
    this.phoneNumber,
  });

  /// The stable identifier of the user for this bot (the `sub` claim).
  final String subject;

  /// The Telegram ID of the user, with [TelegramLoginScope.profile].
  final int? id;

  /// The full name of the user, with [TelegramLoginScope.profile].
  final String? name;

  /// The first name of the user, with [TelegramLoginScope.profile].
  final String? givenName;

  /// The last name of the user, with [TelegramLoginScope.profile].
  final String? familyName;

  /// The username, without `@`, with [TelegramLoginScope.profile].
  final String? username;

  /// The profile photo of the user, with [TelegramLoginScope.profile].
  ///
  /// Telegram can return the address of a photo that does not load: show
  /// something else in that case.
  final Uri? photoUrl;

  /// The phone number in international format, with [TelegramLoginScope.phone].
  final String? phoneNumber;

  // Personal data does not belong in logs.
  @override
  String toString() => 'TelegramUser(subject: $subject)';
}

/// Reads the user from the payload of an encoded [idToken], without verifying
/// its signature.
///
/// Throws a [FormatException] if [idToken] is malformed.
TelegramUser parseTelegramUser(String idToken) {
  final segments = idToken.split('.');
  if (segments.length != 3) {
    throw const FormatException('it does not have three segments.');
  }
  final payload = utf8.decode(
    base64Url.decode(base64Url.normalize(segments[1])),
  );
  final claims = jsonDecode(payload);
  if (claims is! Map<String, Object?>) {
    throw const FormatException('the payload is not a JSON object.');
  }

  // Claims other than `sub` are informative: an unexpected type must not
  // prevent the user from logging in.
  String? string(String claim) => switch (claims[claim]) {
    final String value when value.isNotEmpty => value,
    _ => null,
  };

  return TelegramUser(
    subject:
        string('sub') ??
        (throw const FormatException('the "sub" claim is missing.')),
    id: switch (claims['id']) {
      final int id => id,
      _ => null,
    },
    name: string('name'),
    givenName: string('given_name'),
    familyName: string('family_name'),
    username: string('preferred_username'),
    photoUrl: switch (string('picture')) {
      final url? => Uri.tryParse(url),
      null => null,
    },
    phoneNumber: string('phone_number'),
  );
}
