import 'package:flutter/material.dart';

/// KandIt logo (map pin + "K" arms), drawn as vector shapes.
///
/// NOTE: This is a close recreation of the Figma "KandIt Logo" symbol. When
/// the original SVG is exported from Figma it can replace this widget
/// without changing any call sites.
class KanditLogo extends StatelessWidget {
  const KanditLogo({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'KandIt logo',
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _KanditLogoPainter()),
      ),
    );
  }
}

class _KanditLogoPainter extends CustomPainter {
  static const Color _orange = Color(0xFFFF8A1F);
  static const Color _yellow = Color(0xFFFFC93C);
  static const Color _green = Color(0xFF9AB06C);
  static const Color _hole = Color(0xFFFFFAF1);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 96, size.height / 96);

    final arm = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round;

    arm.color = _yellow;
    canvas.drawLine(const Offset(52, 50), const Offset(82, 19), arm);
    arm.color = _green;
    canvas.drawLine(const Offset(52, 54), const Offset(84, 82), arm);

    final pin = Path()
      ..moveTo(31, 88)
      ..cubicTo(31, 88, 12, 60, 12, 36)
      ..arcToPoint(
        const Offset(50, 36),
        radius: const Radius.circular(19),
        clockwise: true,
      )
      ..cubicTo(50, 60, 31, 88, 31, 88)
      ..close();
    canvas.drawPath(pin, Paint()..color = _orange);
    canvas.drawCircle(const Offset(31, 36), 7, Paint()..color = _hole);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}