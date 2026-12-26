import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'app_identity.dart';
import 'bot.dart';
import 'form_theme.dart';
import 'telegram_form.dart';

/// What this build and BotFather must agree on, ready to copy.
class SetupPanel extends StatelessWidget {
  const SetupPanel({required this.bot, required this.identity, super.key});

  final Bot bot;
  final AppIdentity identity;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Semantics(
                header: true,
                child: Text('Setup details', style: text.titleLarge),
              ),
              Text(
                'In BotFather, open your bot, then Bot Settings, then Login '
                'Widget.',
                style: text.bodyMedium,
              ),
            ],
          ),
        ),
        const _Group('BotFather gives you'),
        for (final entry in _fromBotFather) _SetupRow(entry),
        const _Group('You give BotFather'),
        for (final entry in _forBotFather) _SetupRow(entry),
        const Divider(),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Align(
            alignment: Alignment.centerLeft,
            child: CopyButton(
              'Copy the configuration in Dart',
              text: _dartConfiguration,
            ),
          ),
        ),
      ],
    );
  }

  bool get _isDesktopWithPage =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux);

  List<_Entry> get _fromBotFather => [
    _Entry('Client ID', bot.clientId, ifEmpty: 'Set ${Bot.clientIdKey}'),
    if (!kIsWeb && !_isDesktopWithPage)
      _Entry(
        defaultTargetPlatform == TargetPlatform.android
            ? 'App Link'
            : 'Universal Link',
        bot.loginHost.isEmpty ? '' : bot.redirectUri,
        ifEmpty: 'Set ${bot.loginHostKey}',
        note: switch (identity.isLinkVerified) {
          true => 'Verified by Android.',
          false =>
            'Not verified by Android. Check the package name and the '
                'fingerprint in BotFather, then install the app again.',
          null => null,
        },
        isProblem: identity.isLinkVerified == false,
      ),
  ];

  List<_Entry> get _forBotFather {
    if (kIsWeb) {
      final isLocal = const {'localhost', '127.0.0.1'}.contains(Uri.base.host);
      return [
        _Entry(
          'Address of this page',
          // What Telegram compares: no query, and no fragment.
          '${Uri.base.origin}${Uri.base.path}',
          note: isLocal
              ? 'BotFather does not accept local addresses. Publish the app '
                    'on a site with HTTPS to log in.'
              : 'Register it exactly as it is, final slash included.',
          isProblem: isLocal,
        ),
      ];
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.windows || TargetPlatform.linux => [
        _Entry(
          'Login page',
          bot.loginPage,
          ifEmpty: 'Set ${Bot.loginPageKey}',
          note: 'Register it exactly as it is.',
        ),
      ],
      TargetPlatform.android => [
        _Entry('Package name', identity.appId ?? ''),
        for (final fingerprint in identity.fingerprints)
          _Entry(
            'SHA-256 fingerprint',
            fingerprint,
            note:
                'Of the certificate that signed this build. The one from '
                'Google Play has another: register both.',
          ),
      ],
      _ => [
        _Entry('Bundle ID', identity.appId ?? ''),
        _Entry(
          'Team ID',
          identity.teamId ?? '',
          ifEmpty: 'Choose your team in Xcode',
        ),
      ],
    };
  }

  String get _dartConfiguration {
    String or(String value, String sample) => value.isEmpty ? sample : value;
    final android = or(bot.androidLoginHost, 'app123456-login.tg.dev');
    final apple = or(bot.appleLoginHost, 'app654321-login.tg.dev');
    return '''
final telegramLogin = TelegramNativeLogin(
  TelegramLoginConfig(
    clientId: '${or(bot.clientId, '123456789')}',
    redirectUri: defaultTargetPlatform == TargetPlatform.android
        ? 'https://$android/tglogin'
        : 'https://$apple/tglogin',
    desktop: const TelegramDesktopConfig(
      loginPage: '${or(bot.loginPage, 'https://example.com/telegram-login.html')}',
    ),
  ),
);
''';
  }
}

final class _Entry {
  const _Entry(
    this.label,
    this.value, {
    this.ifEmpty = 'Not available',
    this.note,
    this.isProblem = false,
  });

  final String label;
  final String value;
  final String ifEmpty;
  final String? note;
  final bool isProblem;
}

class _Group extends StatelessWidget {
  const _Group(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      header: true,
      child: Container(
        color: colors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
        child: Text(
          title,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: colors.onPrimary),
        ),
      ),
    );
  }
}

class _SetupRow extends StatelessWidget {
  const _SetupRow(this.entry);

  final _Entry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEmpty = entry.value.isEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(entry.label, style: theme.textTheme.bodyMedium),
              ),
              if (isEmpty)
                const SizedBox(height: 48)
              else
                CopyButton.inline(subject: entry.label, text: entry.value),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SelectableText(
              isEmpty ? entry.ifEmpty : entry.value,
              style: TextStyle(
                fontFamily: monospace,
                fontFeatures: noLigatures,
                fontSize: 15,
                height: 1.45,
                fontWeight: FontWeight.w500,
                color: isEmpty ? theme.colorScheme.error : null,
              ),
            ),
          ),
          if (entry.note case final note?)
            Padding(
              padding: const EdgeInsets.only(top: 8, right: 12),
              child: Text(
                note,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: entry.isProblem ? theme.colorScheme.error : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
