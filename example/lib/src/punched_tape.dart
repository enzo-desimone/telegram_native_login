import 'package:material_ui/material_ui.dart';

/// A strip of teleprinter tape, punched with [text] in a real code: ITA2, five
/// bits per character. It runs while the app waits for an answer.
class PunchedTape extends StatefulWidget {
  const PunchedTape({
    required this.text,
    required this.isRunning,
    required this.height,
    super.key,
  });

  final String text;
  final bool isRunning;
  final double height;

  @override
  State<PunchedTape> createState() => _PunchedTapeState();
}

class _PunchedTapeState extends State<PunchedTape>
    with SingleTickerProviderStateMixin {
  // Teleprinters ran at about seven characters per second.
  static const _characterTime = Duration(milliseconds: 150);

  late final _position = AnimationController(vsync: this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(PunchedTape oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update();
  }

  void _update() {
    _position.duration = _characterTime * ita2(widget.text).length;
    final runs = widget.isRunning && !MediaQuery.disableAnimationsOf(context);
    if (runs == _position.isAnimating) return;
    runs ? _position.repeat() : _position.stop();
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size(double.infinity, widget.height),
          painter: _PunchedTapePainter(
            codes: ita2(widget.text),
            position: _position,
            paper: colors.tertiaryContainer,
            hole: colors.surface,
          ),
        ),
      ),
    );
  }
}

class _PunchedTapePainter extends CustomPainter {
  _PunchedTapePainter({
    required this.codes,
    required this.position,
    required this.paper,
    required this.hole,
  }) : super(repaint: position);

  final List<int> codes;
  final Animation<double> position;
  final Color paper;
  final Color hole;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = paper);

    // Two tracks, the small holes that pull the tape, and three more tracks.
    final pitch = size.height / 7;
    final holes = Path();
    void punch(double x, int row, double diameter) => holes.addOval(
      Rect.fromCircle(
        center: Offset(x, pitch * (row + 1)),
        radius: pitch * diameter / 2,
      ),
    );

    final shift = position.value * codes.length;
    final columns = size.width ~/ pitch + 2;
    for (var column = 0; column < columns; column++) {
      final x = (column + 0.5 - shift % 1) * pitch;
      final code = codes[(column + shift.floor()) % codes.length];
      punch(x, 2, 0.38);
      for (var bit = 0; bit < 5; bit++) {
        if (code >> bit & 1 == 1) punch(x, bit < 2 ? bit : bit + 1, 0.76);
      }
    }
    canvas.drawPath(holes, Paint()..color = hole);
  }

  @override
  bool shouldRepaint(_PunchedTapePainter old) =>
      old.codes != codes || old.paper != paper || old.hole != hole;
}

/// Encodes the letters and spaces of [text] in the International Telegraph
/// Alphabet No. 2, and leaves out everything else.
List<int> ita2(String text) => [
  for (final character in '$text   '.toUpperCase().split('')) ?_ita2[character],
];

const _ita2 = {
  ' ': 0x04, 'A': 0x03, 'B': 0x19, 'C': 0x0E, 'D': 0x09, 'E': 0x01, //
  'F': 0x0D, 'G': 0x1A, 'H': 0x14, 'I': 0x06, 'J': 0x0B, 'K': 0x0F,
  'L': 0x12, 'M': 0x1C, 'N': 0x0C, 'O': 0x18, 'P': 0x16, 'Q': 0x17,
  'R': 0x0A, 'S': 0x05, 'T': 0x10, 'U': 0x07, 'V': 0x1E, 'W': 0x13,
  'X': 0x1D, 'Y': 0x15, 'Z': 0x11,
};
