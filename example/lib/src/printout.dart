import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'form_theme.dart';

/// A line of the message, to print on strips of paper.
final class PrintedLine {
  /// A line in large type, with one strip per word.
  const PrintedLine.large(this.text, {this.isError = false}) : isLarge = true;

  /// A line in small type, on a single strip if it fits.
  const PrintedLine.small(this.text) : isLarge = false, isError = false;

  final String text;
  final bool isLarge;
  final bool isError;
}

/// Prints [lines], the large ones first, a character at a time, on strips of
/// paper pasted on the form as in the telegrams of the past.
class Printout extends StatefulWidget {
  const Printout({
    required this.lines,
    required this.width,
    required this.maxSize,
    this.photo,
    this.photoSize = 0,
    super.key,
  });

  final List<PrintedLine> lines;

  /// The space available. The large type grows until the longest word fills it,
  /// up to [maxSize].
  final double width;
  final double maxSize;

  /// Goes on the right of the lines in small type.
  final Widget? photo;
  final double photoSize;

  @override
  State<Printout> createState() => _PrintoutState();
}

class _PrintoutState extends State<Printout>
    with SingleTickerProviderStateMixin {
  late final _printed = AnimationController(vsync: this);
  bool _hasStarted = false;

  int get _length =>
      [for (final line in widget.lines) line.text.length]
          .fold(0, (sum, length) => sum + length);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted) return;
    _hasStarted = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _printed.value = 1;
    } else {
      _printed
        ..duration = Duration(milliseconds: min(300 + _length * 26, 1600))
        ..forward();
    }
  }

  @override
  void dispose() {
    _printed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = [
      for (final line in widget.lines)
        if (line.isLarge)
          for (final word in line.text.trim().split(RegExp(r'\s+')))
            (line, word),
    ];
    final longestWord = [for (final (_, word) in words) word.characters.length]
        .fold(4, max);

    // The type is large already: it grows less than the rest of the text.
    final scaler = MediaQuery.textScalerOf(context);
    final maxSize = scaler
        .clamp(maxScaleFactor: 1.2)
        .scale(max(22, widget.maxSize));
    final largeSize = (widget.width / (longestWord * 0.6 + 1)).clamp(
      22.0,
      maxSize,
    );
    final smallSize = scaler
        .clamp(maxScaleFactor: 1.6)
        .scale((widget.maxSize * 0.42).clamp(15, 28));
    final smallLength =
        ((widget.width - widget.photoSize) / (smallSize * 0.6) - 1).floor();

    var start = 0;
    var seed = 0;
    Widget strip(PrintedLine line, String text) {
      final begin = start / _length;
      start += text.length;
      return _Strip(
        text: text,
        size: line.isLarge ? largeSize : smallSize,
        isError: line.isError,
        seed: seed++,
        printed: _printed,
        begin: begin,
        end: start / _length,
      );
    }

    // In the order in which they are printed.
    final large = [for (final (line, word) in words) strip(line, word)];
    final small = [
      for (final line in widget.lines)
        if (!line.isLarge)
          for (final part in line.text.characters.slices(max(smallLength, 6)))
            strip(line, part),
    ];

    return Semantics(
      liveRegion: true,
      label: [for (final line in widget.lines) line.text].join(', '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: largeSize * 0.24,
        children: [
          Wrap(
            spacing: largeSize * 0.14,
            runSpacing: largeSize * 0.12,
            children: large,
          ),
          if (small.isNotEmpty || widget.photo != null)
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: smallSize * 0.5,
                    runSpacing: smallSize * 0.36,
                    children: small,
                  ),
                ),
                ?widget.photo,
              ],
            ),
        ],
      ),
    );
  }
}

class _Strip extends StatelessWidget {
  const _Strip({
    required this.text,
    required this.size,
    required this.isError,
    required this.seed,
    required this.printed,
    required this.begin,
    required this.end,
  });

  // Pasted by hand, but always by the same one.
  static const _tilts = [-1.1, 0.8, -0.4, 1.3, -0.7, 0.5];

  final String text;
  final double size;
  final bool isError;
  final int seed;
  final Animation<double> printed;

  /// The part of [printed] in which this strip comes out.
  final double begin;
  final double end;

  /// The paper advances by whole characters, as in a teleprinter.
  double get _printedPart {
    final part = ((printed.value - begin) / (end - begin)).clamp(0.0, 1.0);
    return (part * text.length).ceil() / text.length;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Transform.rotate(
      angle: _tilts[seed % _tilts.length] * pi / 180,
      child: AnimatedBuilder(
        animation: printed,
        builder: (context, child) =>
            ClipRect(clipper: _PrintedPart(_printedPart), child: child),
        child: CustomPaint(
          painter: _StripPainter(colors.tertiaryContainer, seed),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              size * 0.3,
              size * 0.1,
              size * 0.3,
              size * 0.12,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: monospace,
                  fontFeatures: noLigatures,
                  fontWeight: FontWeight.w700,
                  fontSize: size,
                  height: 1.12,
                  letterSpacing: size * -0.03,
                  color: isError
                      ? colors.onErrorContainer
                      : colors.onTertiaryContainer,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows the strip from its left end up to [fraction] of its width.
class _PrintedPart extends CustomClipper<Rect> {
  const _PrintedPart(this.fraction);

  final double fraction;

  // Room for the shadow around the paper.
  @override
  Rect getClip(Size size) => switch (fraction) {
    0 => Rect.zero,
    1 => (Offset.zero & size).inflate(12),
    _ => Rect.fromLTRB(-12, -12, size.width * fraction, size.height + 12),
  };

  @override
  bool shouldReclip(_PrintedPart old) => old.fraction != fraction;
}

/// Paper with ends that were cut by hand.
class _StripPainter extends CustomPainter {
  const _StripPainter(this.color, this.seed);

  final Color color;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(seed);
    double cut() => random.nextDouble() * size.height * 0.055;
    final paper = Path()
      ..moveTo(cut(), 0)
      ..lineTo(size.width - cut(), 0)
      ..lineTo(size.width - cut(), size.height)
      ..lineTo(cut(), size.height)
      ..close();
    canvas
      ..drawPath(
        paper.shift(const Offset(0, 2)),
        Paint()
          ..color = const Color(0x40000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      )
      ..drawPath(paper, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_StripPainter old) =>
      old.color != color || old.seed != seed;
}

extension on Characters {
  /// Splits the characters in groups of [length], or fewer in the last one.
  Iterable<String> slices(int length) sync* {
    for (var rest = this; rest.isNotEmpty; rest = rest.skip(length)) {
      yield '${rest.take(length)}';
    }
  }
}
