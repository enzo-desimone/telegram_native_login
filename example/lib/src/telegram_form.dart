import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:telegram_native_login/telegram_native_login.dart';

import 'form_theme.dart';
import 'login_status.dart';
import 'printout.dart';
import 'punched_tape.dart';

/// The whole screen: a telegram form that fills the window, whatever its shape.
class TelegramForm extends StatelessWidget {
  const TelegramForm({
    required this.status,
    required this.isBotReady,
    required this.scopes,
    required this.onScopesChanged,
    required this.onLogIn,
    required this.onCancel,
    required this.onStartOver,
    required this.onShowSample,
    required this.onToggleSetup,
    this.setup,
    super.key,
  });

  final LoginStatus status;
  final bool isBotReady;
  final Set<TelegramLoginScope> scopes;
  final ValueChanged<Set<TelegramLoginScope>> onScopesChanged;
  final VoidCallback onLogIn;
  final VoidCallback onCancel;
  final VoidCallback onStartOver;
  final VoidCallback onShowSample;
  final VoidCallback onToggleSetup;

  /// The setup details, if the user wants to see them.
  final Widget? setup;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final setup = this.setup;
          final metrics = FormMetrics(
            constraints.biggest,
            showsSetup: setup != null,
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _buildForm(
                        metrics,
                        setupBelow: metrics.isSetupBeside ? null : setup,
                      ),
                    ),
                    const Divider(),
                    _buildActions(metrics),
                  ],
                ),
              ),
              if (metrics.isSetupBeside) ...[
                const VerticalDivider(),
                SizedBox(
                  width: metrics.setupWidth - 2,
                  child: SingleChildScrollView(child: setup),
                ),
              ],
            ],
          );
        },
      ),
    ),
  );

  Widget _buildForm(FormMetrics metrics, {Widget? setupBelow}) =>
      CustomScrollView(
        slivers: [
          // As tall as the space, or more if the content needs it.
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(metrics: metrics),
                PunchedTape(
                  text: switch (status) {
                    LoggedOut() => 'Telegram Native Login',
                    WaitingForTelegram() => 'Waiting for Telegram',
                    LoggedIn(:final result) => 'Hello ${result.user.name}',
                    LoginFailed() => 'Not delivered',
                  },
                  isRunning: status is WaitingForTelegram,
                  height: metrics.punchedTapeHeight,
                ),
                _Scopes(
                  metrics: metrics,
                  scopes: scopes,
                  onChanged: status is WaitingForTelegram
                      ? null
                      : onScopesChanged,
                ),
                const Divider(),
                Expanded(
                  child: _Message(
                    metrics: metrics,
                    status: status,
                    isBotReady: isBotReady,
                    onShowSample: onShowSample,
                  ),
                ),
              ],
            ),
          ),
          if (setupBelow != null)
            SliverToBoxAdapter(
              child: Column(
                children: [
                  const Divider(),
                  _ScrollsIntoView(child: setupBelow),
                ],
              ),
            ),
        ],
      );

  Widget _buildActions(FormMetrics metrics) {
    final isStacked = metrics.isNarrow && !metrics.isShort;
    final (label, icon, onPressed) = switch (status) {
      WaitingForTelegram() => ('Cancel', null, onCancel),
      LoggedIn() => ('Start over', null, onStartOver),
      LoggedOut() || LoginFailed() => (
        'Log in with Telegram',
        Icons.telegram,
        isBotReady ? onLogIn : null,
      ),
    };
    final mainButton = _BlockButton(
      label: label,
      icon: icon,
      metrics: metrics,
      onPressed: onPressed,
    );
    final setupButton = SizedBox(
      height: isStacked ? 56 : null,
      child: TextButton(
        onPressed: onToggleSetup,
        child: Text(
          setup == null ? 'Show setup details' : 'Hide setup details',
          textAlign: TextAlign.center,
        ),
      ),
    );
    return isStacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [mainButton, setupButton],
          )
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: mainButton),
                SizedBox(
                  width: metrics.isNarrow ? 120 : metrics.sideCell,
                  child: setupButton,
                ),
              ],
            ),
          );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.metrics});

  final FormMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final size = metrics.titleSize;
    final title = Semantics(
      header: true,
      label: 'Telegram Native Login',
      excludeSemantics: true,
      child: Text(
        metrics.isShort ? 'Telegram Native Login' : 'Telegram\nNative Login',
        // Its size already follows the window.
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: size,
          height: 0.98,
          letterSpacing: size * -0.035,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    final platform = Text(
      _platformName,
      style: text.titleLarge?.copyWith(fontSize: metrics.isShort ? 18 : 24),
    );
    final padding = EdgeInsets.symmetric(
      horizontal: metrics.gutter,
      vertical: metrics.isShort ? 12 : metrics.gutter * 0.7,
    );
    if (metrics.isNarrow) return Padding(padding: padding, child: title);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(padding: padding, child: title),
          ),
          const VerticalDivider(),
          Container(
            width: metrics.sideCell - 2,
            padding: EdgeInsets.all(metrics.isShort ? 10 : 16),
            alignment: Alignment.bottomLeft,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!metrics.isShort) Text('Sent from', style: text.bodyMedium),
                platform,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// What to ask the user for.
class _Scopes extends StatelessWidget {
  const _Scopes({
    required this.metrics,
    required this.scopes,
    required this.onChanged,
  });

  final FormMetrics metrics;
  final Set<TelegramLoginScope> scopes;
  final ValueChanged<Set<TelegramLoginScope>>? onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    // The padding of the tick boxes makes up for the rest of the gutter.
    padding: EdgeInsets.symmetric(
      horizontal: metrics.gutter - 12,
      vertical: metrics.isShort ? 0 : 8,
    ),
    child: Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('Ask for', style: Theme.of(context).textTheme.bodyMedium),
        ),
        for (final (scope, label) in const [
          (TelegramLoginScope.profile, 'Profile'),
          (TelegramLoginScope.phone, 'Phone number'),
          (TelegramLoginScope.botAccess, 'Messages from the bot'),
        ])
          _TickBox(
            label: label,
            isTicked: scopes.contains(scope),
            onChanged: switch (onChanged) {
              null => null,
              final onChanged => (isTicked) => onChanged(
                isTicked ? {...scopes, scope} : scopes.difference({scope}),
              ),
            },
          ),
      ],
    ),
  );
}

class _TickBox extends StatelessWidget {
  const _TickBox({
    required this.label,
    required this.isTicked,
    required this.onChanged,
  });

  final String label;
  final bool isTicked;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      checked: isTicked,
      child: TextButton(
        onPressed: switch (onChanged) {
          null => null,
          final onChanged => () => onChanged(!isTicked),
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            CustomPaint(
              size: const Size.square(18),
              painter: _TickPainter(
                Theme.of(context).colorScheme.onSurface,
                isTicked: isTicked,
              ),
            ),
            Flexible(child: Text(label)),
          ],
        ),
      ),
    ),
  );
}

/// A box ticked with a pen, whose strokes leave the box.
class _TickPainter extends CustomPainter {
  const _TickPainter(this.color, {required this.isTicked});

  final Color color;
  final bool isTicked;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;
    canvas.drawRect(box.deflate(1), pen);
    if (!isTicked) return;
    pen.strokeWidth = 3.4;
    canvas
      ..drawLine(
        const Offset(1, 2.5),
        box.bottomRight + const Offset(1, 0),
        pen,
      )
      ..drawLine(
        box.topRight + const Offset(2, -2.5),
        const Offset(2, 16),
        pen,
      );
  }

  @override
  bool shouldRepaint(_TickPainter old) =>
      old.isTicked != isTicked || old.color != color;
}

/// The space for the message, which depends on how the login is going.
class _Message extends StatelessWidget {
  const _Message({
    required this.metrics,
    required this.status,
    required this.isBotReady,
    required this.onShowSample,
  });

  final FormMetrics metrics;
  final LoginStatus status;
  final bool isBotReady;
  final VoidCallback onShowSample;

  @override
  Widget build(BuildContext context) {
    final (List<PrintedLine> lines, Widget details) = switch (status) {
      LoggedOut() when !isBotReady => (
        const [PrintedLine.large('No bot yet')],
        _Paragraph(
          'Run the app with --dart-define-from-file=bot.json, as shown in the '
          'README. Without a bot, you can still see how an answer looks.',
          action: OutlinedButton(
            onPressed: onShowSample,
            child: const Text('Print a sample answer'),
          ),
        ),
      ),
      LoggedOut() => (
        const [PrintedLine.large('Your name goes here')],
        const _Paragraph('Log in to print Telegram\'s answer.'),
      ),
      WaitingForTelegram() => (
        const [PrintedLine.large('Waiting for Telegram')],
        _Paragraph(_waitingHint),
      ),
      LoggedIn(:final result, :final isSample) => (
        [
          PrintedLine.large(result.user.name ?? 'Telegram user'),
          if (result.user.username case final username?)
            PrintedLine.small('@$username'),
          if (result.user.phoneNumber case final phoneNumber?)
            PrintedLine.small('+$phoneNumber'),
          PrintedLine.small('ID ${result.user.id ?? result.user.subject}'),
        ],
        isSample
            ? const _Stamped('Sample', 'This user is invented.')
            : _Stamped(
                'Not verified',
                'This is what the ID token says. Your server has to check it '
                    'before trusting it.',
                action: CopyButton('Copy the ID token', text: result.idToken),
              ),
      ),
      LoginFailed(:final error) => (
        [
          const PrintedLine.large('Not delivered', isError: true),
          PrintedLine.small(error.code.name),
        ],
        _Paragraph('${error.message}${_adviceFor(error.code)}'),
      ),
    };
    final user = switch (status) {
      LoggedIn(:final result) => result.user,
      _ => null,
    };
    final photoSize = metrics.isNarrow
        ? min(112.0, metrics.contentWidth * 0.32)
        : (metrics.contentWidth * 0.24).clamp(
            110.0,
            metrics.isShort ? 130.0 : 260.0,
          );
    final isPhotoBeside = user != null && !metrics.isNarrow;
    final isPhotoInside = user != null && metrics.isNarrow;

    final message = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: metrics.isShort ? 14 : 24,
      children: [
        Printout(
          key: ValueKey(status),
          lines: lines,
          width: metrics.contentWidth - (isPhotoBeside ? photoSize + 32 : 0),
          maxSize: metrics.stripSize,
          photo: isPhotoInside ? _Photo(user, size: photoSize) : null,
          photoSize: isPhotoInside ? photoSize : 0,
        ),
        // Unlike a column, a wrap knows how tall a child narrower than itself
        // is, which decides whether the form scrolls.
        Wrap(children: [details]),
      ],
    );
    return CustomPaint(
      painter: _RuledPaper(Theme.of(context).colorScheme.onSurface),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: metrics.gutter,
          vertical: metrics.isShort ? 16 : 28,
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: isPhotoBeside
              ? Row(
                  spacing: 32,
                  children: [
                    Expanded(child: message),
                    _Photo(user, size: photoSize),
                  ],
                )
              : message,
        ),
      ),
    );
  }
}

/// The lines to write on.
class _RuledPaper extends CustomPainter {
  const _RuledPaper(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()..color = color.withValues(alpha: 0.2);
    for (var y = 48.0; y < size.height; y += 48) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), pen);
    }
  }

  @override
  bool shouldRepaint(_RuledPaper old) => old.color != color;
}

class _Paragraph extends StatelessWidget {
  const _Paragraph(this.text, {this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          // Covers the lines of the form, which would strike the text through.
          ColoredBox(
            color: theme.colorScheme.surface,
            child: Text(text, style: theme.textTheme.bodyLarge),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// A paragraph with a rubber stamp.
class _Stamped extends StatelessWidget {
  const _Stamped(this.stamp, this.text, {this.action});

  final String stamp;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return Wrap(
      spacing: 28,
      runSpacing: 20,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Transform.rotate(
          angle: -0.07,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(color: color, width: 3.5),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              stamp,
              style: TextStyle(
                color: color,
                fontSize: 24,
                height: 1.1,
                letterSpacing: -0.4,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: _Paragraph(text, action: action),
        ),
      ],
    );
  }
}

/// The profile photo, or the initial of the user if there is none to load.
class _Photo extends StatelessWidget {
  const _Photo(this.user, {required this.size});

  final TelegramUser user;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Transform.rotate(
        angle: 0.035,
        child: Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(size * 0.045),
          decoration: BoxDecoration(
            color: colors.tertiaryContainer,
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                offset: Offset(0, 3),
                blurRadius: 6,
              ),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(
                color: colors.onTertiaryContainer,
                alignment: Alignment.center,
                child: Text(
                  (user.name ?? user.subject).characters.first,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    color: colors.tertiaryContainer,
                    fontFamily: monospace,
                    fontSize: size * 0.6,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (user.photoUrl case final photoUrl?)
                Image.network(
                  '$photoUrl',
                  fit: BoxFit.cover,
                  // Telegram also returns the address of photos that do not
                  // load: the initial stays visible.
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  // On the web, browsers only show photos of other sites this
                  // way.
                  webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The main action, as large as its cell.
class _BlockButton extends StatelessWidget {
  const _BlockButton({
    required this.label,
    required this.icon,
    required this.metrics,
    required this.onPressed,
  });

  final String label;
  final IconData? icon;
  final FormMetrics metrics;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: Size.fromHeight(metrics.buttonHeight),
      alignment: Alignment.centerLeft,
      padding: EdgeInsets.symmetric(horizontal: metrics.gutter, vertical: 12),
    ),
    child: Row(
      spacing: 14,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: metrics.isShort || metrics.isNarrow ? 22 : 28,
              height: 1.15,
              letterSpacing: -0.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (icon case final icon?)
          Icon(icon, size: metrics.isShort || metrics.isNarrow ? 32 : 40),
      ],
    ),
  );
}

/// Copies [text], and says so.
class CopyButton extends StatefulWidget {
  /// A button that stands on its own.
  const CopyButton(this.label, {required this.text, super.key})
    : subject = null;

  /// A button next to the value that it copies. Screen readers also read the
  /// [subject].
  const CopyButton.inline({
    required String this.subject,
    required this.text,
    super.key,
  }) : label = 'Copy';

  final String label;
  final String? subject;
  final String text;

  @override
  State<CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<CopyButton> {
  bool _isCopied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted) return;
    setState(() => _isCopied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _isCopied = false);
  }

  @override
  Widget build(BuildContext context) {
    final icon = Icon(_isCopied ? Icons.check : Icons.copy, size: 18);
    final label = _isCopied ? 'Copied' : widget.label;
    return switch (widget.subject) {
      null => OutlinedButton.icon(
        onPressed: _copy,
        icon: icon,
        label: Text(label),
      ),
      final subject => TextButton.icon(
        onPressed: _copy,
        icon: icon,
        label: Text(label, semanticsLabel: '$label $subject'),
      ),
    };
  }
}

/// Brings [child] into view when it appears.
class _ScrollsIntoView extends StatefulWidget {
  const _ScrollsIntoView({required this.child});

  final Widget child;

  @override
  State<_ScrollsIntoView> createState() => _ScrollsIntoViewState();
}

class _ScrollsIntoViewState extends State<_ScrollsIntoView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 450),
        curve: Curves.easeOutQuart,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

String get _platformName => kIsWeb
    ? 'Web'
    : switch (defaultTargetPlatform) {
        TargetPlatform.android => 'Android',
        TargetPlatform.iOS => 'iOS',
        TargetPlatform.macOS => 'macOS',
        TargetPlatform.windows => 'Windows',
        TargetPlatform.linux => 'Linux',
        TargetPlatform.fuchsia => 'Fuchsia',
      };

String get _waitingHint => kIsWeb
    ? 'Finish in the Telegram window that just opened.'
    : switch (defaultTargetPlatform) {
        TargetPlatform.windows ||
        TargetPlatform.linux => 'Finish in your browser, then come back here.',
        _ => 'Finish in Telegram: you come back here on your own.',
      };

String _adviceFor(TelegramLoginErrorCode code) => switch (code) {
  TelegramLoginErrorCode.network => '\nCheck your connection and try again.',
  TelegramLoginErrorCode.server ||
  TelegramLoginErrorCode.invalidConfiguration =>
    '\nCompare the setup details with the ones in BotFather.',
  _ => '',
};
