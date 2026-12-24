import 'dart:math';

import 'package:material_ui/material_ui.dart';

const _yellow = Color(0xFFFFCD1C);
const _ink = Color(0xFF131B66);
const _night = Color(0xFF0B1040);
const _paper = Color(0xFFFFFEFA);
const _red = Color(0xFFB0001A);

/// A telegram form: blue ink on yellow paper by day, the opposite by night.
///
/// The strips that carry the answer use `tertiaryContainer`.
ThemeData formTheme(Brightness brightness) {
  final colors = switch (brightness) {
    Brightness.light => const ColorScheme.light(
      surface: _yellow,
      onSurface: _ink,
      primary: _ink,
      onPrimary: _paper,
      tertiaryContainer: _paper,
      onTertiaryContainer: _ink,
      error: _red,
      onErrorContainer: _red,
    ),
    Brightness.dark => const ColorScheme.dark(
      surface: _night,
      onSurface: Color(0xFFFFDC5E),
      primary: _yellow,
      onPrimary: _night,
      tertiaryContainer: _yellow,
      onTertiaryContainer: _night,
      error: Color(0xFFFF9C94),
      onErrorContainer: _red,
    ),
  };
  final base = ThemeData(
    colorScheme: colors,
    fontFamily: 'Libre Franklin',
    splashFactory: NoSplash.splashFactory,
  );
  final text = base.textTheme.apply(
    bodyColor: colors.onSurface,
    displayColor: colors.onSurface,
  );

  // The same outline marks the focused control everywhere.
  WidgetStateProperty<BorderSide?> focusOutline(Color color) =>
      WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? BorderSide(color: color, width: 3)
            : null,
      );

  return base.copyWith(
    textTheme: text.copyWith(
      titleLarge: text.titleLarge?.copyWith(
        fontFeatures: noLigatures,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      bodyLarge: text.bodyLarge?.copyWith(
        fontFeatures: noLigatures,
        fontSize: 17,
        height: 1.45,
        letterSpacing: 0,
        fontWeight: FontWeight.w500,
      ),
      bodyMedium: text.bodyMedium?.copyWith(
        fontFeatures: noLigatures,
        fontSize: 15,
        height: 1.4,
        letterSpacing: 0,
        fontWeight: FontWeight.w500,
      ),
      labelLarge: text.labelLarge?.copyWith(
        fontFeatures: noLigatures,
        fontSize: 15,
        letterSpacing: 0,
        fontWeight: FontWeight.w800,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: colors.onSurface,
      thickness: 2,
      space: 2,
    ),
    textSelectionTheme: TextSelectionThemeData(
      selectionColor: colors.primary.withValues(alpha: 0.28),
      selectionHandleColor: colors.primary,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(
        colors.onSurface.withValues(alpha: 0.7),
      ),
      radius: Radius.zero,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: const RoundedRectangleBorder(),
        disabledBackgroundColor: colors.primary.withValues(alpha: 0.12),
        disabledForegroundColor: colors.onSurface.withValues(alpha: 0.72),
      ).copyWith(side: focusOutline(colors.onPrimary)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            shape: const RoundedRectangleBorder(),
            foregroundColor: colors.onSurface,
            backgroundColor: colors.surface,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                color: colors.onSurface,
                width: states.contains(WidgetState.focused) ? 4 : 2,
              ),
            ),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: const RoundedRectangleBorder(),
        foregroundColor: colors.onSurface,
        disabledForegroundColor: colors.onSurface.withValues(alpha: 0.72),
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ).copyWith(side: focusOutline(colors.onSurface)),
    ),
  );
}

/// The typeface of what a machine prints: the strips, and the values to copy.
const monospace = 'JetBrains Mono';

/// Keeps the characters apart: "fi" loses its dot, and "://" its spacing.
const noLigatures = [FontFeature.disable('liga'), FontFeature.disable('calt')];

/// The measures of the form, which follow both sides of the window: a phone in
/// landscape is as short as it is wide.
final class FormMetrics {
  FormMetrics(this.window, {required bool showsSetup})
    : isSetupBeside = showsSetup && window.width >= 960;

  final Size window;

  /// Whether the setup goes beside the form, instead of below it.
  final bool isSetupBeside;

  double get setupWidth =>
      isSetupBeside ? (window.width * 0.36).clamp(380, 560) : window.width;

  /// The width of the form, without the setup beside it.
  double get width => window.width - (isSetupBeside ? setupWidth : 0);

  bool get isNarrow => width < 600;
  bool get isShort => window.height < 520;

  double get gutter => (width * 0.045).clamp(16, 56);

  /// The width of the cell on the right of the title and of the button.
  double get sideCell => (width * 0.27).clamp(180, 300);

  double get titleSize {
    final available = contentWidth - (isNarrow ? 0 : sideCell);
    return isShort
        ? (available / 11).clamp(24, 40)
        : (available / 6.4).clamp(34, window.height * 0.13);
  }

  double get contentWidth => width - 2 * gutter;

  /// The largest type on the strips of paper.
  double get stripSize => min(
    contentWidth * 0.135,
    window.height * (isShort ? 0.11 : 0.095),
  ).clamp(26, 120);

  double get punchedTapeHeight => isShort ? 30 : (isNarrow ? 44 : 56);

  double get buttonHeight => isShort ? 60 : (isNarrow ? 72 : 88);
}
