import 'package:flutter/widgets.dart';
import 'package:path_drawing/path_drawing.dart';

import 'palette.dart';

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, required this.width});

  final double width;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Axon',
    child: CustomPaint(size: Size(width, width * 34 / 121), painter: _Logo()),
  );
}

class _Logo extends CustomPainter {
  static final _letters = parseSvgPathData(
    'M0 18Q0 3 14 3Q20 3 23 7V4H32V32H22V29Q19 33 13 33Q0 33 0 18'
    'M10 18A6 6 0 1 0 22 18A6 6 0 1 0 10 18'
    'M32 4H44L49 11L54 4H66L55 18L66 32H54L49 25L44 32H32L43 18Z'
    'M92 4H102V7Q106 3 111 3Q121 3 121 15V32H111V17Q111 12 107 12'
    'Q102 12 102 18V32H92Z',
  )..fillType = PathFillType.evenOdd;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = InkColors.cream;
    canvas.scale(size.width / 121);
    canvas.drawPath(_letters, paint);
    canvas.drawCircle(const Offset(77, 18), 15, paint);
    canvas.drawCircle(const Offset(80, 15), 6, paint..color = InkColors.blue);
    canvas.drawCircle(const Offset(82, 13), 2, paint..color = InkColors.cream);
  }

  @override
  bool shouldRepaint(_Logo oldDelegate) => false;
}
