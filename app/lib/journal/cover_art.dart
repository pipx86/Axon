import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:path_drawing/path_drawing.dart';

import '../design/halftone.dart';
import '../design/palette.dart';
import '../design/print.dart';
import '../features/focus/album.dart';
import '../features/focus/stamp_art.dart';
import 'format.dart';

/// Never expose a daily original until all three stages are complete.
class IssuePrints extends StatefulWidget {
  const IssuePrints({super.key, required this.progress, this.earned})
    : assert((progress == 3) == (earned != null));
  final int progress;
  final StampArt? earned;

  @override
  State<IssuePrints> createState() => _IssuePrintsState();
}

class _IssuePrintsState extends State<IssuePrints>
    with SingleTickerProviderStateMixin {
  static const _prints = [
    StampArt((motif: Motif.whale, large: true, small: false), 1),
    StampArt((motif: Motif.train, large: false, small: true), 2),
    StampArt((motif: Motif.rocket, large: false, small: true), 3),
  ];

  late final _fan = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    reverseDuration: const Duration(milliseconds: 190),
  );
  double _lean = 0;
  bool _hover = false;

  @override
  void dispose() {
    _fan.dispose();
    super.dispose();
  }

  void _point(Offset point, double width) {
    final next = (2 * point.dx / width - 1).clamp(-1.0, 1.0);
    if ((next - _lean).abs() > .025) setState(() => _lean = next);
  }

  void _settle() {
    if (!_hover) _fan.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final earned = widget.earned;
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, size) {
          final width = size.maxWidth;
          final unit = math.min(width / 390, size.maxHeight / 218);
          Widget stamp(int slot) {
            final main = slot == 0;
            final side = (main ? 196.0 : 133.0) * unit;
            return AnimatedBuilder(
              animation: _fan,
              builder: (_, art) {
                final f = still
                    ? 0.0
                    : Curves.easeOutCubic.transform(_fan.value);
                final tilt =
                    (main ? -.13 : slot * .24) +
                    f * (.075 * _lean + slot * .12);
                return Transform.translate(
                  offset:
                      Offset(
                        (earned == null ? slot * (99 + f * 13) : -19.0) +
                            _lean * 9 * f,
                        (slot == 0 ? -4 : 9 + slot * 6) +
                            f * (slot == 0 ? -6 : -14 - _lean * slot * 10),
                      ) *
                      unit,
                  child: Transform.rotate(angle: tilt, child: art),
                );
              },
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: earned ?? _prints[(widget.progress + slot) % 3],
                  size: Size.square(side),
                ),
              ),
            );
          }

          return MouseRegion(
            onEnter: still
                ? null
                : (event) {
                    _hover = true;
                    _point(event.localPosition, width);
                    _fan.forward();
                  },
            onHover: still
                ? null
                : (event) => _point(event.localPosition, width),
            onExit: (_) {
              _hover = false;
              _settle();
            },
            child: GestureDetector(
              excludeFromSemantics: true,
              behavior: HitTestBehavior.opaque,
              // A drag over the prints belongs entirely to the scroll view.
              onTapUp: still
                  ? null
                  : (event) async {
                      _point(event.localPosition, width);
                      try {
                        await _fan.forward().orCancel;
                        _settle();
                      } on TickerCanceled {
                        // A new interaction took control of the fan.
                      }
                    },
              child: RepaintBoundary(
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    const Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(painter: PostBackdrop()),
                      ),
                    ),
                    if (earned == null) ...[stamp(-1), stamp(1)],
                    stamp(0),
                    if (earned != null)
                      Transform.translate(
                        offset: const Offset(81, 50) * unit,
                        child: Transform.rotate(
                          angle: .13,
                          child: Transform.scale(
                            scale: unit * .78,
                            child: const _Postmark(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The postmark is also the date of the issue. Large text uses a regular
/// caption instead of trying to squeeze the date into the die.
class Dateline extends StatelessWidget {
  const Dateline({super.key, required this.date, required this.width});
  final DateTime date;
  final double width;

  @override
  Widget build(BuildContext context) {
    final day = weekdays[date.weekday - 1];
    final digits =
        '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}';
    return Semantics(
      label: '$day, ${calendarDate(date)} ${date.year}',
      excludeSemantics: true,
      child: Transform.rotate(
        angle: .19,
        child: SizedBox.square(
          dimension: width,
          child: FittedBox(
            child: CustomPaint(
              painter: const _Cancel(),
              child: SizedBox.square(
                dimension: 94,
                child: DefaultTextStyle(
                  style: const TextStyle(
                    fontFamily: 'IBM Plex Mono',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1,
                    color: InkColors.cream,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(day.toUpperCase(), textScaler: TextScaler.noScaling),
                      const SizedBox(height: 10),
                      Text(
                        digits,
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(fontSize: 21),
                      ),
                      const SizedBox(height: 10),
                      Text('${date.year}', textScaler: TextScaler.noScaling),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Cancel extends CustomPainter {
  const _Cancel();

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..color = InkColors.cream
      ..strokeWidth = 2;
    const c = Offset(47, 47);
    canvas.drawCircle(c, 45, pen);
    canvas.drawCircle(c, 40, pen..strokeWidth = 1);
    for (final y in [32.0, 62.0]) {
      canvas.drawLine(Offset(5, y), Offset(89, y), pen..strokeWidth = 1.6);
    }
    for (final x in [30.0, 64.0]) {
      canvas.drawCircle(Offset(x, 21), 2.3, pen..style = PaintingStyle.fill);
    }
  }

  @override
  bool shouldRepaint(_Cancel oldDelegate) => false;
}

class Perforation extends StatelessWidget {
  const Perforation({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 7,
    child: CustomPaint(painter: _Tear(context.inks.paper)),
  );
}

class _Tear extends CustomPainter {
  const _Tear(this.paper);
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final pitch = size.width / (size.width / 14).round();
    final ink = Paint()..color = paper;
    for (var x = pitch / 2; x < size.width; x += pitch) {
      canvas.drawCircle(Offset(x, size.height), pitch * .38, ink);
    }
  }

  @override
  bool shouldRepaint(_Tear oldDelegate) => paper != oldDelegate.paper;
}

class _Postmark extends StatelessWidget {
  const _Postmark();

  @override
  Widget build(BuildContext context) => Container(
    color: InkColors.cream,
    padding: const EdgeInsets.all(3),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: InkColors.blue, width: 3),
      ),
      child: const Padding(
        padding: EdgeInsets.fromLTRB(13, 6, 12, 8),
        child: Text(
          'ПРОЙДЕНО',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: 'Oswald',
            height: 1,
            fontSize: 32,
            letterSpacing: 2,
            color: InkColors.blue,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ),
  );
}

class PostBackdrop extends CustomPainter {
  const PostBackdrop();
  static ui.Image? _print;
  static Future<void> load() async {
    _print = await loadPrint('assets/post.webp');
  }

  static final _dots = halftone(diameter: 2.1, pitch: 4.5, staggered: true);
  static final _cloud = parseSvgPathData(
    'M0 22Q9 11 22 15C28-7 52-5 67 11Q87 8 94 21L129 26H0Z M15 31H94L61 34Z',
  );
  static final _trail = parseSvgPathData(
    'M-100 0 Q-85-7-70 0 T-40 0 T-10 0 T20 0 T50 0 T80 0 T110 0',
  );
  static final _star = parseSvgPathData(
    'M0 -14Q1 -1 11 0Q1 1 0 14Q-1 1 -11 0Q-1 -1 0 -14Z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(size.width / 390, size.height / 218);
    final sky = _print;
    if (sky != null) {
      // The WebP includes bleed at both edges. Crop the margins, not the sun.
      canvas.drawImageRect(
        sky,
        Rect.fromCenter(
          center: Offset(sky.width / 2, sky.height / 2),
          width: 3 * size.width / unit,
          height: sky.height.toDouble(),
        ),
        Rect.fromCenter(
          center: size.center(Offset.zero),
          width: size.width,
          height: unit * 218,
        ),
        Paint()..filterQuality = FilterQuality.low,
      );
      return;
    }
    final paint = Paint()..color = InkColors.orange;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(unit);
    canvas.drawCircle(const Offset(20, -3), 101, paint);
    canvas.save();
    canvas.translate(20, -3);
    canvas.rotate(-.27);
    canvas.clipRect(const Rect.fromLTRB(-105, -68, 105, 105));
    canvas.drawCircle(Offset.zero, 101, _dots);
    canvas.restore();
    paint.color = InkColors.cream;
    canvas.drawPath(_cloud.shift(const Offset(-207, -67)), paint);
    canvas.drawPath(_cloud.shift(const Offset(108, -84)), paint);
    canvas.drawPath(_star.shift(const Offset(-88, -78)), paint);
    canvas.drawPath(_star.shift(const Offset(159, -21)), paint);
    canvas.save();
    canvas.rotate(-.115);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final x = size.width / (2 * unit);
    for (final y in [35.0, 43.0, 51.0, 59.0]) {
      for (final side in [-1, 1]) {
        canvas.drawPath(_trail.shift(Offset(side * x, y)), paint);
      }
    }
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(PostBackdrop oldDelegate) => false;
}
