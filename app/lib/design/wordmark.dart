import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_drawing/path_drawing.dart';

import 'palette.dart';

class Wordmark extends StatefulWidget {
  const Wordmark({
    super.key,
    required this.width,
    this.gaze,
    this.intro,
    this.onEye,
  });

  final double width;
  final VoidCallback? onEye;
  final ValueListenable<Offset?>? gaze;
  final Animation<double>? intro;

  @override
  State<Wordmark> createState() => _WordmarkState();
}

class _WordmarkState extends State<Wordmark>
    with SingleTickerProviderStateMixin {
  AnimationController? _tap;
  AnimationController get _hop => _tap ??= AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
  );
  static const _rest = Offset(3, -3);
  final _pupil = ValueNotifier(_rest);
  int _taps = 0;
  Timer? _calm;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.onEye != null &&
        (!TickerMode.valuesOf(context).enabled ||
            ModalRoute.isCurrentOf(context) == false)) {
      _calm?.cancel();
      _taps = 0;
    }
  }

  void _poke() {
    _calm?.cancel();
    if (_taps == 3) {
      _tap?.reset();
      setState(() => _taps = 0);
      widget.onEye!();
      return;
    }
    setState(() => _taps++);
    if (!MediaQuery.disableAnimationsOf(context)) _hop.forward(from: 0);
    if (!MediaQuery.accessibleNavigationOf(context)) {
      _calm = Timer(
        const Duration(seconds: 4),
        () => setState(() => _taps = 0),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    widget.gaze?.addListener(_look);
  }

  @override
  void didUpdateWidget(Wordmark oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.gaze != widget.gaze) {
      oldWidget.gaze?.removeListener(_look);
      widget.gaze?.addListener(_look);
    }
  }

  void _look() {
    final pointer = widget.gaze?.value;
    if (pointer == null) {
      _pupil.value = _rest;
      return;
    }
    final box = context.findRenderObject() as RenderBox;
    final delta =
        box.globalToLocal(pointer) -
        Offset(widget.width * 77 / 121, box.size.height / 2);
    _pupil.value = delta / math.max(3, delta.distance / 6);
  }

  @override
  void dispose() {
    widget.gaze?.removeListener(_look);
    _calm?.cancel();
    _pupil.dispose();
    _tap?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    void hop() {
      if (widget.intro == null && !still && _taps == 0) _hop.forward(from: 0);
    }

    final logo = RepaintBoundary(
      child: ValueListenableBuilder<Offset>(
        valueListenable: _pupil,
        builder: (_, offset, _) => TweenAnimationBuilder<Offset>(
          tween: Tween(end: still ? _rest : offset),
          curve: Curves.easeOutCubic,
          duration: const Duration(milliseconds: 115),
          builder: (_, gaze, _) => CustomPaint(
            size: Size(widget.width, widget.width * 34 / 121),
            painter: _Logo(
              gaze,
              widget.intro ?? _hop,
              widget.intro != null,
              still,
              _taps,
            ),
          ),
        ),
      ),
    );
    return Semantics(
      label: 'Axon',
      child: MouseRegion(
        onEnter: (_) => hop(),
        child: Listener(
          onPointerDown: widget.onEye == null ? (_) => hop() : null,
          behavior: HitTestBehavior.opaque,
          child: widget.onEye == null
              ? logo
              : SizedBox(
                  height: 48,
                  width: widget.width,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      logo,
                      Positioned(
                        left: widget.width * 77 / 121 - 24,
                        child: Semantics(
                          button: true,
                          label: 'Глаз в логотипе',
                          value: switch (_taps) {
                            1 => 'Удивлён',
                            2 => 'Прищурился',
                            3 => 'Сердится',
                            _ => null,
                          },
                          hint: _taps == 3
                              ? 'Открыть секретный выпуск'
                              : 'Коснись несколько раз',
                          child: InkResponse(
                            onTap: _poke,
                            radius: 22,
                            child: const SizedBox.square(dimension: 48),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _Logo extends CustomPainter {
  _Logo(this.gaze, this.hop, this.intro, this.still, this.taps)
    : super(repaint: hop);
  final int taps;
  final Offset gaze;
  final Animation<double> hop;
  final bool intro;
  final bool still;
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
    final t = still ? 0.0 : hop.value;
    // A little compression before take-off and on landing keeps the baseline fixed.
    double arc(double start, double end) {
      final x = ((t - start) / (end - start)).clamp(0.0, 1.0);
      return 4 * x * (1 - x);
    }

    final lift = arc(.11, .62) + .29 * arc(.68, .94);
    final squash = .19 * arc(0, .11) + .21 * arc(.60, .71) + .08 * arc(.93, 1);
    final angry = taps == 3;
    final jump = intro ? 22 : (taps == 1 ? 10 : 7);
    final shake = angry ? math.sin(8 * math.pi * t) * (1 - t) * 2.4 : 0.0;
    canvas.translate(
      77 + shake,
      18 - (taps < 2 ? jump : 2) * lift + 15 * squash,
    );
    canvas.scale(1 + .35 * squash, 1 - squash);
    canvas.save();
    if (taps >= 2) {
      // The top lid cuts into the letter; keep the pupil behind it.
      final tilt = angry ? 7.0 : 1.5;
      final lid = -6.0 + 5 * arc(.1, .53);
      canvas.clipPath(
        Path()
          ..moveTo(-16, lid - tilt)
          ..lineTo(16, lid + tilt)
          ..lineTo(16, 16)
          ..lineTo(-16, 16)
          ..close(),
      );
    }
    canvas.drawCircle(
      Offset.zero,
      15,
      paint..color = angry ? InkColors.orange : InkColors.cream,
    );
    if (taps < 2) {
      canvas.translate(gaze.dx * (1 - lift) - 3 * lift, gaze.dy);
      canvas.scale(1, 1 - .93 * arc(.56, .74));
    } else {
      canvas.translate(gaze.dx * .6, 3 + gaze.dy * .3);
    }
    canvas.scale(angry ? .44 : 1.0, angry ? 1.25 : 1.0);
    canvas.drawCircle(
      Offset.zero,
      taps == 1 ? 8 : 6,
      paint..color = angry ? InkColors.ink : InkColors.blue,
    );
    canvas.drawCircle(const Offset(2, -2), 2, paint..color = InkColors.cream);
    canvas.restore();
    if (angry) {
      canvas.drawLine(
        const Offset(-12, -16),
        const Offset(12, -5),
        paint
          ..color = InkColors.orange
          ..strokeWidth = 3.2,
      );
    }
  }

  @override
  bool shouldRepaint(_Logo oldDelegate) =>
      taps != oldDelegate.taps ||
      gaze != oldDelegate.gaze ||
      hop != oldDelegate.hop ||
      still != oldDelegate.still ||
      intro != oldDelegate.intro;
}
