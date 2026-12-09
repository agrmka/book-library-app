import 'package:material_ui/material_ui.dart';

/// The app's mark: a simple lotus in line art (our own drawing).
class LotusMark extends StatelessWidget {
  const LotusMark({super.key, this.width = 40, this.color = Colors.white, this.strokeWidth = 1.6});
  final double width;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size(width, width * 80 / 120), painter: _LotusPainter(color, strokeWidth)),
  );
}

class _LotusPainter extends CustomPainter {
  _LotusPainter(this.color, this.strokeWidth);
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 120 x 80 grid, then scaled.
    final sx = size.width / 120, sy = size.height / 80;
    canvas.save();
    canvas.scale(sx, sy);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth / sx
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Centre petal.
    canvas.drawPath(
      Path()
        ..moveTo(60, 70)
        ..cubicTo(48, 56, 48, 34, 60, 14)
        ..cubicTo(72, 34, 72, 56, 60, 70),
      p,
    );
    // Inner side petals.
    canvas.drawPath(
      Path()
        ..moveTo(60, 70)
        ..cubicTo(44, 64, 34, 50, 32, 32)
        ..cubicTo(48, 36, 58, 50, 60, 70),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(60, 70)
        ..cubicTo(76, 64, 86, 50, 88, 32)
        ..cubicTo(72, 36, 62, 50, 60, 70),
      p,
    );
    // Outer petals.
    canvas.drawPath(
      Path()
        ..moveTo(60, 70)
        ..cubicTo(40, 72, 22, 64, 12, 50)
        ..cubicTo(30, 48, 46, 56, 60, 70),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(60, 70)
        ..cubicTo(80, 72, 98, 64, 108, 50)
        ..cubicTo(90, 48, 74, 56, 60, 70),
      p,
    );
    canvas.drawLine(const Offset(20, 74), const Offset(100, 74), p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LotusPainter old) => old.color != color || old.strokeWidth != strokeWidth;
}
