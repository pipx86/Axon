import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:flutter/widgets.dart';
import 'package:path_drawing/path_drawing.dart';

import '../../design/palette.dart';
import 'armor.dart';

const _label = TextStyle(
  inherit: false,
  fontFamily: 'IBM Plex Mono',
  fontWeight: FontWeight.w700,
  fontSize: 10,
  letterSpacing: .6,
  color: InkColors.ink,
);

Paint _fill(Color color) => Paint()..color = color;

Paint _stroke(double width, [Color color = InkColors.ink]) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..color = color;

final _ink = _fill(InkColors.ink);
final _paper = _fill(InkColors.cream);

// The SVG pattern is anchored to the drawing's origin, not to the mask.
// Cache the point lattice in pattern space and draw it in one call per mask.
class _Halftone {
  _Halftone(String data) : _mask = parseSvgPathData(data);

  static const _angle = 25 * math.pi / 180;
  static const _radius = 1.15;
  static final _dots = _stroke(2 * _radius)..strokeCap = StrokeCap.round;

  final Path _mask;
  late final Float32List _points = _makePoints();

  Float32List _makePoints() {
    final bounds = _mask
        .transform(Matrix4.rotationZ(-_angle).storage)
        .getBounds()
        .inflate(_radius);
    final left = ((bounds.left - 2) / 4).ceil();
    final top = ((bounds.top - 2) / 4).ceil();
    final right = ((bounds.right - 2) / 4).floor();
    final bottom = ((bounds.bottom - 2) / 4).floor();
    final points = Float32List(2 * (right - left + 1) * (bottom - top + 1));
    var i = 0;
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        points[i++] = x * 4.0 + 2;
        points[i++] = y * 4.0 + 2;
      }
    }
    return points;
  }

  void paint(Canvas canvas) {
    canvas.save();
    canvas.clipPath(_mask);
    canvas.rotate(_angle);
    canvas.drawRawPoints(PointMode.points, _points, _dots);
    canvas.restore();
  }
}

typedef _Fills = ({Color wings, Color body, Color motors});

// One set of paths for all three illustrations, the tap targets and the dashes.
abstract final class _Plane {
  static final _wings = parseSvgPathData(
    'M-10-80L-136-47Q-150-44-150-29V1Q-149 9-137 9L-10 5H10'
    'L137 9Q149 9 150 1V-29Q150-44 136-47L10-80Z',
  );
  static final _body = parseSvgPathData(
    'M0-137C-22-133-19-71-17-20L-8 93L-54 106Q-62 108-61 126'
    'L-6 124L0 140L6 124L61 126Q62 108 54 106L8 93L17-20'
    'C19-71 22-133 0-137Z',
  );
  static final _motor = parseSvgPathData(
    'M-11-86Q0-95 11-86L12-28Q11-10 0-6Q-11-10-12-28Z',
  );
  static Path _pair(Path motor) => Path()
    ..addPath(motor, const Offset(-54, 0))
    ..addPath(motor, const Offset(54, 0));

  static final _motors = _pair(_motor);
  static final _panels = parseSvgPathData(
    'M-145-10L-17-16M145-10L17-16M-102-56V6M102-56V6M-84-12V7'
    'M84-12V7M-10 69H10M-7 96H7M-16-30H16M-15-57H15M0 89V133M-54 118H54',
  );
  static final _cockpit = parseSvgPathData(
    'M-12-94Q0-112 12-94L11-85Q0-95-11-85Z',
  );
  static final _detail = parseSvgPathData(
    'M0-103V-91M-12-80H12M-12-75H12M-83-90H-25M25-90H83',
  );
  static final _stripes = parseSvgPathData(
    'M-65-79H-43M43-79H65M-65-68H-43M43-68H65',
  );
  static final _shading = [
    _Halftone('M-149-10L-17-16L-17 4L-144 8Z'),
    _Halftone('M149-10L17-16L17 4L144 8Z'),
    _Halftone('M0-76L17-75L7 93L0 121Z'),
  ];
  static const _hits = [
    Offset(-137, -25),
    Offset(-122, -28),
    Offset(-114, -37),
    Offset(-113, -14),
    Offset(-95, -45),
    Offset(-89, -24),
    Offset(-72, -30),
    Offset(-77, -8),
    Offset(-29, -42),
    Offset(27, -26),
    Offset(73, -37),
    Offset(84, -46),
    Offset(80, -17),
    Offset(96, -26),
    Offset(119, -31),
    Offset(132, -19),
    Offset(116, -7),
    Offset(101, -42),
    Offset(-24, 115),
    Offset(-37, 112),
    Offset(41, 116),
    Offset(10, 2),
    Offset(-7, 26),
    Offset(4, 39),
    Offset(-2, 56),
  ];
  static final _hitFill = _fill(const Color(0xffff5428));
  static final _hitEdge = _stroke(.7);
  static final _outline = _stroke(2.3);
  static final _diagramOutline = _stroke(2);
  static final _fine = _stroke(1.45);
  static final _heavy = _stroke(5);

  static Zone? zoneAt(Offset position) {
    if (_motors.contains(position)) return Zone.motors;
    if (_body.contains(position)) return Zone.body;
    if (_wings.contains(position)) return Zone.wings;
    return null;
  }

  static void shadow(Canvas canvas) {
    canvas.drawPath(_wings, _ink);
    canvas.drawPath(_body, _ink);
    canvas.drawPath(_motors, _ink);
  }

  static Path _dash(Path path) =>
      dashPath(path, dashArray: CircularIntervalList<double>(const [12, 9]));

  static final _dashed = Path()
    ..addPath(_dash(_wings), Offset.zero)
    ..addPath(_dash(_body), Offset.zero)
    ..addPath(_pair(_dash(_motor)), Offset.zero);

  static void missing(Canvas canvas) => canvas.drawPath(_dashed, _heavy);

  static void paint(Canvas canvas, {_Fills? fills}) {
    final edge = fills == null ? _outline : _diagramOutline;
    canvas.drawPath(_wings, fills == null ? _paper : _fill(fills.wings));
    canvas.drawPath(_wings, edge);
    canvas.drawPath(_body, fills == null ? _paper : _fill(fills.body));
    canvas.drawPath(_body, edge);
    canvas.drawPath(_motors, fills == null ? _paper : _fill(fills.motors));
    canvas.drawPath(_motors, edge);
    canvas.drawPath(_panels, _fine);
    canvas.drawPath(_cockpit, _ink);
    canvas.drawPath(_cockpit, _fine);
    canvas.drawPath(_detail, _fine);
    canvas.drawPath(_stripes, _heavy);
    for (final mask in _shading) {
      mask.paint(canvas);
    }
    for (final hit in _hits) {
      canvas.drawCircle(hit, 4.25, _hitFill);
      canvas.drawCircle(hit, 4.25, _hitEdge);
    }
  }
}

class CoverArt extends StatelessWidget {
  const CoverArt({super.key});

  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: CustomPaint(
      size: Size.infinite,
      painter: _CoverPainter(),
      isComplex: true,
    ),
  );
}

class _CoverPainter extends CustomPainter {
  const _CoverPainter();

  static const _scene = Size(390, 340);
  static final _sun = _fill(InkColors.orange);
  static final _sunShade = _Halftone('M90 184A131 131 0 0 0 349 184Z');
  static final _cloud = parseSvgPathData(
    'M0 31Q6 16 24 20C28-7 67-7 75 13Q98 10 101 26L141 31ZM16 36H175L82 39Z',
  );
  static final _cloudShade = _Halftone(
    'M20 31Q39 16 54 27Q68 10 84 20L131 31Z',
  );
  static final _streaks = parseSvgPathData(
    'M-20 354L168 94M15 366L203 106M80 355L268 95M120 350L308 90'
    'M27 89h24m-12-12v24M345 244h18m-9-9v18',
  );
  static final _line = _stroke(1.3, InkColors.cream);

  void _drawCloud(Canvas canvas, double x, double y, double scale) {
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(scale);
    canvas.drawPath(_cloud, _paper);
    _cloudShade.paint(canvas);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fitted = applyBoxFit(BoxFit.contain, _scene, size).destination;
    final offset = Alignment.center
        .inscribe(fitted, Offset.zero & size)
        .topLeft;
    canvas.save();
    // Clouds extend beyond the SVG viewBox to the edges of the page.
    canvas.clipRect(Offset.zero & size);
    canvas.translate(offset.dx, offset.dy);
    canvas.scale(fitted.width / _scene.width);
    canvas.drawCircle(const Offset(220, 163), 131, _sun);
    _sunShade.paint(canvas);
    _drawCloud(canvas, 272, 51, 1.2);
    _drawCloud(canvas, -45, 173, 1.3);
    canvas.drawPath(_streaks, _line);
    canvas.save();
    canvas.translate(197, 171);
    canvas.rotate(34 * math.pi / 180);
    canvas.scale(1.09);
    canvas.save();
    canvas.translate(6, 7);
    _Plane.shadow(canvas);
    canvas.restore();
    _Plane.paint(canvas);
    canvas.restore();
    _drawCloud(canvas, 237, 269, 1.32);
    _drawCloud(canvas, -44, 281, .93);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CoverPainter oldDelegate) => false;
}

class _SelectionTween extends Tween<_Fills> {
  _SelectionTween(Zone? selected)
    : super(
        end: (
          wings: selected == Zone.wings ? InkColors.orange : InkColors.cream,
          body: selected == Zone.body ? InkColors.orange : InkColors.cream,
          motors: selected == Zone.motors ? InkColors.orange : InkColors.cream,
        ),
      );

  @override
  _Fills lerp(double t) => (
    wings: Color.lerp(begin!.wings, end!.wings, t)!,
    body: Color.lerp(begin!.body, end!.body, t)!,
    motors: Color.lerp(begin!.motors, end!.motors, t)!,
  );
}

class PlaneDiagram extends StatelessWidget {
  const PlaneDiagram({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final Zone? selected;
  final ValueChanged<Zone> onSelect;

  static const _size = Size(370, 300);
  static const _center = Offset(185, 150);

  static Widget _marker(String text, double x, double y) => Positioned(
    left: _center.dx + x,
    top: 0,
    child: IgnorePointer(
      child: Baseline(
        baseline: _center.dy + y,
        baselineType: TextBaseline.alphabetic,
        child: Text(
          text,
          style: _label.copyWith(color: InkColors.blue),
          textScaler: TextScaler.noScaling,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final tween = _SelectionTween(selected);
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox.fromSize(
        size: _size,
        child: ExcludeSemantics(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Inside the FittedBox, tap positions already use SVG coordinates.
              MouseRegion(
                cursor: SystemMouseCursors.click,
                hitTestBehavior: HitTestBehavior.deferToChild,
                child: GestureDetector(
                  onTapUp: (event) {
                    final zone = _Plane.zoneAt(event.localPosition - _center);
                    if (zone != null) onSelect(zone);
                  },
                  child: MediaQuery.disableAnimationsOf(context)
                      ? CustomPaint(painter: _DiagramPainter(tween.end!))
                      : TweenAnimationBuilder<_Fills>(
                          tween: tween,
                          duration: const Duration(milliseconds: 160),
                          curve: Curves.ease,
                          builder: (context, fills, child) =>
                              CustomPaint(painter: _DiagramPainter(fills)),
                        ),
                ),
              ),
              _marker('А', -155, 30),
              _marker('Б', 17, 119),
              _marker('В', 68, -102),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiagramPainter extends CustomPainter {
  const _DiagramPainter(this.fills);

  final _Fills fills;
  static final _grid = _makeGrid();
  static final _gridLine = _stroke(.6, InkColors.blue.withValues(alpha: .32));
  static final _leaders = parseSvgPathData(
    'M-146 24l12-17M25 114l-22-5M65-103L54-88',
  );
  static final _leaderLine = _stroke(1, InkColors.blue);

  static Path _makeGrid() {
    final path = Path();
    for (double x = -180; x <= 180; x += 18) {
      path.moveTo(x, -150);
      path.lineTo(x, 150);
    }
    for (double y = -144; y <= 144; y += 18) {
      path.moveTo(-185, y);
      path.lineTo(185, y);
    }
    return path;
  }

  @override
  bool hitTest(Offset position) =>
      _Plane.zoneAt(position - PlaneDiagram._center) != null;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(PlaneDiagram._center.dx, PlaneDiagram._center.dy);
    canvas.drawPath(_grid, _gridLine);
    _Plane.paint(canvas, fills: fills);
    canvas.drawPath(_leaders, _leaderLine);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DiagramPainter oldDelegate) => oldDelegate.fills != fills;
}

class FleetArt extends StatelessWidget {
  const FleetArt({super.key});

  @override
  Widget build(BuildContext context) {
    const missing = CustomPaint(painter: _FleetPainter(missing: true));
    return IgnorePointer(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 342,
          height: 208,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const CustomPaint(painter: _FleetPainter(missing: false)),
              if (MediaQuery.disableAnimationsOf(context))
                missing
              else
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 600),
                  curve: const Interval(.25, 1, curve: Curves.easeOut),
                  builder: (context, value, child) =>
                      Opacity(opacity: value, child: child),
                  child: missing,
                ),
              const Positioned(
                left: 0,
                right: 0,
                top: 169,
                bottom: 0,
                child: FittedBox(
                  alignment: Alignment.topLeft,
                  fit: BoxFit.scaleDown,
                  child: Baseline(
                    baseline: 21,
                    baselineType: TextBaseline.alphabetic,
                    child: Text('СХЕМА · ПУНКТИР — НЕТ ДАННЫХ', style: _label),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FleetPainter extends CustomPainter {
  const _FleetPainter({required this.missing});

  final bool missing;
  static final _line = _stroke(1);
  static const _lost = {1, 4, 6};

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 8; i++) {
      if (_lost.contains(i) != missing) continue;
      canvas.save();
      canvas.translate(42.0 + 86 * (i % 4), 42.0 + 80 * (i ~/ 4));
      canvas.scale(.227);
      if (missing) {
        _Plane.missing(canvas);
      } else {
        _Plane.paint(canvas);
      }
      canvas.restore();
    }
    if (!missing) {
      canvas.drawLine(const Offset(0, 169), const Offset(342, 169), _line);
    }
  }

  @override
  bool shouldRepaint(_FleetPainter oldDelegate) =>
      oldDelegate.missing != missing;
}
