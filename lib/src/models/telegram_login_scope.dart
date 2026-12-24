/// What an app can ask the user for, in addition to their identity.
enum TelegramLoginScope {
  /// The name, username and profile photo of the user.
  profile('profile'),

  /// The verified phone number of the user, who has to agree to share it.
  phone('phone'),

  /// Permission for the bot to send messages to the user.
  botAccess('telegram:bot_access');

  const TelegramLoginScope(this.value);

  /// The OAuth name of the scope.
  final String value;
}
