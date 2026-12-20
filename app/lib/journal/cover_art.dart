import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:flutter/widgets.dart';

import '../design/palette.dart';

/// The lookout: a magnifying glass printed over a sun and an orbital grid.
class Lookout extends StatelessWidget {
  const Lookout({super.key, required this.progress});
  final int progress;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 720),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => CustomPaint(
          painter: _LookoutPainter(t, progress),
          size: Size.infinite,
        ),
      ),
    ),
  );
}

class _LookoutPainter extends CustomPainter {
  const _LookoutPainter(this.t, this.progress);
  final double t;
  final int progress;

  static const _cream = InkColors.cream;
  static const _ink = InkColors.ink;
  static const _blue = InkColors.blue;
  static const _orange = InkColors.orange;
  static final _dots = Float32List.fromList([
    for (var y = -24; y <= 24; y++)
      for (var x = -26; x <= 26; x++) ...[x * 4.5 + (y.isOdd ? 2 : 0), y * 4.5],
  ]);
  static final _shade = Paint()
    ..strokeWidth = 2.2
    ..strokeCap = StrokeCap.round
    ..color = _ink;
  static final _eye = Path()
    ..moveTo(-86, 0)
    ..cubicTo(-40, -59, 38, -66, 86, 0)
    ..cubicTo(42, 62, -45, 59, -86, 0)
    ..close();
  static final _iris = _engrave();

  static Path _engrave() {
    final lines = Path();
    for (var i = 0; i < 80; i++) {
      final a = math.pi * i / 40;
      final x = math.cos(a), y = math.sin(a);
      final inner = 25.0 + (i % 3) * 2;
      lines
        ..moveTo(x * inner, y * inner)
        ..lineTo(39 * x, 39 * y);
    }
    return lines;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 390, size.height / 248);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    final paint = Paint();
    Paint fill(Color c) => paint
      ..style = PaintingStyle.fill
      ..color = c;
    Paint pen(Color c, double width) => paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = c;
    void star(double x, double y, double r) {
      final path = Path()
        ..moveTo(x - r, y)
        ..quadraticBezierTo(x, y, x, y - r * 1.35)
        ..quadraticBezierTo(x, y, x + r, y)
        ..quadraticBezierTo(x, y, x, y + r * 1.35)
        ..quadraticBezierTo(x, y, x - r, y);
      canvas.drawPath(path, fill(_cream));
    }

    void shade(Path mask) {
      canvas.save();
      canvas.clipPath(mask);
      canvas.rotate(.16);
      canvas.drawRawPoints(PointMode.points, _dots, _shade);
      canvas.restore();
    }

    canvas.save();
    canvas.translate(16, 0);
    canvas.drawCircle(Offset.zero, 107, fill(_orange));
    shade(
      Path()
        ..addArc(const Rect.fromLTWH(-107, -107, 214, 214), .18, math.pi - .36)
        ..close(),
    );
    canvas.restore();
    canvas.save();
    canvas.rotate(-.29);
    for (final h in [42.0, 56.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 401, height: h * 2),
        pen(_cream, 1),
      );
    }
    canvas.drawCircle(const Offset(-159, -34), 5, fill(_cream));
    canvas.drawCircle(const Offset(135, -41), 3, fill(_cream));
    canvas.restore();
    star(-138, -57, 14);
    star(141, -86, 8);
    star(156, 15, 12);
    star(-120, 89, 7);
    for (final p in [
      const Offset(-164, 80),
      const Offset(172, -27),
      const Offset(82, -98),
    ]) {
      canvas.drawLine(
        p - const Offset(6, 0),
        p + const Offset(6, 0),
        pen(_cream, 1.3),
      );
      canvas.drawLine(p - const Offset(0, 6), p + const Offset(0, 6), paint);
    }

    canvas.translate(-15, -8);
    canvas.rotate(-.13 + (1 - t) * .18);
    // The handle sits behind the ring, like a second pass of the press.
    canvas.save();
    canvas.rotate(.79);
    final grip = RRect.fromRectAndRadius(
      const Rect.fromLTWH(108, -16, 82, 32),
      const Radius.circular(7),
    );
    canvas.drawRect(const Rect.fromLTWH(78, -10, 50, 20), fill(_ink));
    canvas.drawRRect(grip.shift(const Offset(6, 4)), fill(_ink));
    canvas.drawRRect(grip, fill(_cream));
    canvas.drawRRect(grip, pen(_ink, 3));
    canvas.drawRect(const Rect.fromLTWH(119, -16, 7, 32), fill(_ink));
    for (double x = 132; x < 182; x += 5) {
      canvas.drawLine(Offset(x, 14), Offset(x + 5, 3), pen(_ink, 1.8));
    }
    canvas.restore();
    canvas.drawCircle(const Offset(5, 6), 97, fill(_ink));
    canvas.drawCircle(Offset.zero, 97, fill(_cream));
    canvas.drawCircle(Offset.zero, 97, pen(_ink, 3));
    canvas.drawCircle(Offset.zero, 88, pen(_ink, 2));
    canvas.drawCircle(Offset.zero, 84, fill(_cream));
    for (var i = 0; i < 36; i++) {
      final a = i * math.pi / 18;
      final x = math.cos(a), y = math.sin(a);
      if (y.abs() < .32) continue;
      final radius = 73 - y.abs() * 20 + i % 3;
      canvas.drawLine(
        Offset(radius * x, radius * y),
        Offset(80 * x, 80 * y),
        pen(_ink, i.isEven ? 1.7 : 1),
      );
    }
    canvas.drawPath(_eye, fill(_cream));
    canvas.save();
    canvas.clipPath(_eye);
    canvas.translate(-13 * (1 - t) + (progress - 1.5) * 3, -2);
    canvas.drawCircle(Offset.zero, 45, fill(_blue));
    canvas.drawCircle(Offset.zero, 45, pen(_ink, 2.4));
    canvas.drawPath(_iris, pen(_cream, 1.25));
    canvas.drawCircle(Offset.zero, 23, fill(_ink));
    canvas.drawCircle(const Offset(9, -10), 8, fill(_cream));
    canvas.drawCircle(const Offset(-6, 7), 3, fill(_cream));
    canvas.restore();
    canvas.drawPath(_eye, pen(_ink, 3.8));
    canvas.drawPath(
      Path()
        ..moveTo(-71, -23)
        ..quadraticBezierTo(2, -88, 68, -27),
      pen(_ink, 1.6),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LookoutPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.progress != progress;
}
