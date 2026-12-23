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
    _pupil.dispose();
    _tap?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    void hop() {
      if (widget.intro == null && !still) _hop.forward(from: 0);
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
          onPointerDown: (_) => hop(),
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
                          child: InkResponse(
                            onTap: widget.onEye,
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
  _Logo(this.gaze, this.hop, this.intro, this.still) : super(repaint: hop);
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
    canvas.translate(77, 18 - (intro ? 22 : 7) * lift + 15 * squash);
    canvas.scale(1 + .35 * squash, 1 - squash);
    canvas.drawCircle(Offset.zero, 15, paint);
    canvas.translate(gaze.dx * (1 - lift) - 3 * lift, gaze.dy);
    canvas.scale(1, 1 - .93 * arc(.56, .74));
    canvas.drawCircle(Offset.zero, 6, paint..color = InkColors.blue);
    canvas.drawCircle(const Offset(2, -2), 2, paint..color = InkColors.cream);
  }

  @override
  bool shouldRepaint(_Logo oldDelegate) =>
      gaze != oldDelegate.gaze ||
      hop != oldDelegate.hop ||
      still != oldDelegate.still ||
      intro != oldDelegate.intro;
}
