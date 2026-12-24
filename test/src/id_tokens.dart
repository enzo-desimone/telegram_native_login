import 'dart:convert';

/// Encodes [claims] as an unsigned ID token.
String encodeIdToken(Object? claims) {
  String segment(Object? value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${segment({'alg': 'none'})}.${segment(claims)}.signature';
}
