import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';

import '../design/halftone.dart';
import '../design/journal.dart';
import '../design/palette.dart';
import '../design/paper.dart';

// A loose insert: no TrainingRun, camera, media download or saved result.
void openEye(BuildContext context) {
  showDialog<void>(
    context: context,
    useSafeArea: false,
    builder: (_) => const _Extra(),
  );
}

class _Extra extends StatefulWidget {
  const _Extra();

  @override
  State<_Extra> createState() => _ExtraState();
}

class _ExtraState extends State<_Extra> with TickerProviderStateMixin {
  late final _film = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 8600),
  );
  late final _release = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1050),
    value: 1,
  );
  final _point = ValueNotifier(Offset.zero);
  late final _print = _EyePrint(_film, _release, _point);
  bool? _still;
  bool _slit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (_still == still) return;
    _still = still;
    _slit = false;
    _replay();
  }

  void _replay() {
    _release.value = 1;
    if (_still!) {
      _film.value = _slit ? .75 : 1;
    } else {
      _film.forward(from: 0);
    }
  }

  void _provoke() {
    if (_still!) {
      setState(() => _slit = !_slit);
      _replay();
    } else {
      _film.forward(from: .59);
    }
  }

  @override
  void dispose() {
    _point.dispose();
    _film.dispose();
    _release.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Paper(
    background: InkColors.ink,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final width = bounds.maxWidth;
        final still = _still!;
        void aim(PointerEvent e) {
          final p = e.localPosition;
          _point.value = Offset(
            (2.4 * (p.dx / width - .5)).clamp(-1.0, 1.0),
            (3.2 * (p.dy / bounds.maxHeight - .5)).clamp(-1.0, 1.0),
          );
          if (!_release.isDismissed) _release.reset();
        }

        void release(PointerEvent _) => _release.forward();

        return MouseRegion(
          onExit: still ? null : release,
          onHover: (event) {
            // A trailing touch hover on web must not cancel the return to the film.
            if (!still && event.kind != PointerDeviceKind.touch) aim(event);
          },
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: still ? null : aim,
            onPointerMove: still ? null : aim,
            onPointerCancel: still ? null : release,
            onPointerUp: still ? null : release,
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: bounds.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 6, 6, 0),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Caption('Секретный выпуск   /   № 00'),
                              ),
                              IconButton(
                                tooltip: 'Закрыть выпуск',
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(
                                  Icons.close,
                                  color: InkColors.cream,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(
                          height: 1,
                          thickness: 1.5,
                          color: InkColors.cream,
                          indent: 20,
                          endIndent: 20,
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                      child: Headline('Не моргай.', width * .152),
                    ),
                    Semantics(
                      button: true,
                      label: 'Гравюра с глазом',
                      value: still
                          ? (_slit ? 'Узкий зрачок' : 'Круглый зрачок')
                          : null,
                      hint: 'Изменить зрачок',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _provoke,
                        child: RepaintBoundary(
                          child: CustomPaint(
                            size: Size(width, width * .82),
                            painter: _print,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            still ? 'Коснись глаза — зрачок изменится.' : 'Веди пальцем или мышью по экрану. А теперь коснись глаза.',
                          ),
                          const SizedBox(height: 14),
                          if (still)
                            IssueAction(
                              _slit
                                  ? 'Вернуть круглый зрачок'
                                  : 'Сузить зрачок',
                              _provoke,
                              light: true,
                            )
                          else
                            IssueAction('Ещё раз', _replay, light: true),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

const _black = InkColors.ink;
const _paper = InkColors.cream;
const _red = InkColors.orange;
const _blue = InkColors.blue;

/// One silent take. Only the plate repaints; the clock stops on the last frame.
class _EyePrint extends CustomPainter {
  _EyePrint(this.film, this.release, this.point)
    : super(repaint: Listenable.merge([film, release, point]));

  final Animation<double> film, release;
  final ValueNotifier<Offset> point;
  final _brush = Paint();
  final _pen = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  static final _dots = halftone(pitch: 3.8, diameter: 2.45, angle: .37);
  static final _rays = _cutRays();
  static final _orbit = Path()
    ..addOval(const Rect.fromLTRB(-199, -54, 199, 54));
  static final _star = Path()
    ..moveTo(0, -14)
    ..quadraticBezierTo(1, -1, 11, 0)
    ..quadraticBezierTo(1, 1, 0, 14)
    ..quadraticBezierTo(-1, 1, -11, 0)
    ..quadraticBezierTo(-1, -1, 0, -14)
    ..close();

  // Engrave the iris once, not one draw call per fibre on every frame.
  static Path _cutRays() {
    final path = Path();
    for (var i = 0; i < 96; i++) {
      final a = i * math.pi / 48;
      final tip = Offset.fromDirection(a, 33 + (i * 13 % 25).toDouble());
      final l = Offset.fromDirection(a - .027, 71);
      final r = Offset.fromDirection(a + .014, 71);
      path
        ..moveTo(l.dx, l.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(r.dx, r.dy)
        ..close();
    }
    return path;
  }

  Paint _stroke(Color ink, double width) => _pen
    ..color = ink
    ..strokeWidth = width;

  @override
  void paint(Canvas canvas, Size size) {
    final t = film.value * 8.6;
    double sweep(double start, double end) {
      final v = ((t - start) / (end - start)).clamp(0.0, 1.0);
      return v * v * (3 - 2 * v);
    }

    double blink(double at) =>
        sweep(at, at + .085) - sweep(at + .093, at + .245);
    final shut = 1 - sweep(0, .35) + blink(1.86) + blink(4.62) + blink(7.44);
    final slit = sweep(5.14, 5.63) - sweep(7.50, 7.88);
    final pulse = sweep(1.05, 1.9) - sweep(2.06, 2.4);
    final scan = Offset(
      -.82 * sweep(.52, .75) +
          1.68 * sweep(1.92, 2.19) -
          .86 * sweep(3.21, 3.54) -
          .61 * sweep(5.89, 6.12) +
          1.24 * sweep(6.76, 6.99) -
          .63 * sweep(7.48, 7.86),
      .42 * sweep(.5, .8) - .85 * sweep(2, 2.29) + .43 * sweep(3.18, 3.58),
    );
    final follow =
        1 -
        Curves.easeInOut.transform(
          ((release.value - .65) / .35).clamp(0.0, 1.0),
        );
    final look = Offset.lerp(scan, point.value, follow)!;
    final iris = Offset(look.dx * 74, look.dy * 35);
    final opening = (1 - shut) * (1 - .18 * slit);
    final swell = sweep(2.33, 3.9) - sweep(4.52, 5.18);

    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / 390);
    _sky(canvas);
    final lid = Path()
      ..moveTo(-177, 2)
      ..cubicTo(-86, -119 * opening + 10, 79, -120 * opening + 10, 177, 1)
      ..cubicTo(80, 104 * opening + 10, -87, 105 * opening + 10, -177, 2)
      ..close();
    canvas.drawPath(lid, _brush..color = _paper);
    canvas.save();
    canvas.clipPath(lid);
    canvas.drawOval(const Rect.fromLTRB(-202, -83, -88, 82), _dots);
    canvas.drawOval(const Rect.fromLTRB(88, -84, 202, 82), _dots);
    canvas.save();
    canvas.translate(iris.dx, iris.dy);
    canvas.scale(1 + .11 * slit);
    canvas.drawCircle(Offset.zero, 75, _brush..color = _black);
    canvas.drawCircle(Offset.zero, 69, _brush..color = _red);
    canvas.drawPath(_rays, _brush..color = _black);
    canvas.drawCircle(Offset.zero, 61, _stroke(_black, 1.4));
    final r = 32 + 17 * swell - 16 * pulse;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: r * 2 * (1 - .83 * slit),
        height: r * 2 + 30 * slit,
      ),
      _brush..color = _black,
    );
    canvas.translate(-20 - iris.dx * .16, -24 - iris.dy * .17);
    _brush.color = _paper;
    for (int i = 0; i < 4; i++) {
      canvas.drawRect(
        Rect.fromLTWH((i % 2) * 11.0, (i ~/ 2) * 11.0, 9, 9),
        _brush,
      );
    }
    canvas.drawCircle(const Offset(27, 30), 3.7, _brush);
    canvas.restore();
    canvas.restore();
    canvas.drawPath(lid, _stroke(_black, 7));
    final crease = Path()
      ..moveTo(-154, -26)
      ..cubicTo(-80, -126 + 28 * slit, 72, -126 + 28 * slit, 156, -27)
      ..moveTo(-130, 53)
      ..quadraticBezierTo(-7, 138, 130, 54);
    canvas.drawPath(crease, _stroke(_black, 4));
    canvas.save();
    canvas.translate(0, -6);
    canvas.drawPath(crease, _stroke(_red, 1.8));
    canvas.restore();
  }

  void _sky(Canvas canvas) {
    canvas.drawCircle(const Offset(7, -4), 130, _brush..color = _blue);
    canvas.drawCircle(const Offset(7, -4), 130, _dots);
    canvas.save();
    canvas.rotate(-.53);
    canvas.drawPath(_orbit, _stroke(_paper, 1));
    canvas.drawCircle(const Offset(159, -32), 4, _brush);
    canvas.restore();
    for (final p in const [Offset(-144, -106), Offset(139, 96)]) {
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.drawPath(_star, _brush..color = _paper);
      canvas.restore();
    }
    for (var i = 0; i < 2; i++) {
      canvas.save();
      if (i == 1) canvas.rotate(math.pi);
      canvas.drawLine(
        const Offset(0, -122),
        const Offset(0, -148),
        _stroke(_red, 2),
      );
      canvas.drawLine(const Offset(-6, -138), const Offset(6, -138), _pen);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_EyePrint oldDelegate) => oldDelegate.film != film;
}
