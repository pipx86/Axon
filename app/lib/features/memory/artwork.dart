import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:path_drawing/path_drawing.dart';

import '../../design/halftone.dart';
import '../../design/palette.dart';
import 'harbor.dart';
import 'scene.dart';

part 'harbor_art.dart';

const _ink = InkColors.ink;
const _paper = InkColors.cream;
const _blue = InkColors.blue;
const _orange = InkColors.orange;

// The full poster and its proof details use the same printing plates. Only
// constant SVG outlines go through this cache, never text or session data.
class _Press {
  _Press(this.canvas);

  final Canvas canvas;
  final _fill = Paint();
  final _outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  static final _plates = <String, Path>{};
  static Path _plate(String data) => _plates[data] ??= parseSvgPathData(data);

  Paint _pen(double width, Color color) => _outline
    ..strokeWidth = width
    ..color = color;

  void path(String data, Color? color, [double width = 2, Color edge = _ink]) {
    final shape = _plate(data);
    if (color != null) canvas.drawPath(shape, _fill..color = color);
    if (width > 0) canvas.drawPath(shape, _pen(width, edge));
  }

  void box(
    double x,
    double y,
    double w,
    double h,
    Color color, [
    double radius = 0,
    double width = 0,
  ]) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, w, h),
      Radius.circular(radius),
    );
    canvas.drawRRect(rect, _fill..color = color);
    if (width > 0) canvas.drawRRect(rect, _pen(width, _ink));
  }

  void disc(double x, double y, double r, Color color, [double width = 0]) {
    final center = Offset(x, y);
    canvas.drawCircle(center, r, _fill..color = color);
    if (width > 0) canvas.drawCircle(center, r, _pen(width, _ink));
  }

  void type(String text, double x, double y, double size, Color color) {
    final label = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Oswald',
          fontWeight: FontWeight.w700,
          fontSize: size,
          height: 1,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(x - label.width / 2, y - label.height / 2));
    label.dispose();
  }

  static final _dots = halftone(diameter: 1.7, angle: 25 * math.pi / 180);

  void screen(String mask) {
    final shape = _plate(mask);
    canvas.drawPath(shape, _dots);
  }

  void emblem(Sticker sign) {
    box(-22, -21, 44, 42, _paper, 3, 2.2);
    switch (sign) {
      case Sticker.star:
        path(
          'M0 -16L5 -6L17 -5L8 3L11 15L0 9L-11 15L-8 3L-17 -5L-5 -6Z',
          _blue,
          1.2,
        );
      case Sticker.bolt:
        path('M1 -17H14L3 -4H12L-11 17L-4 3H-14Z', _blue, 1.2);
      case Sticker.heart:
        path('M0 -8C-12 -24 -29 -4 0 15C29 -4 12 -24 0 -8Z', _blue, 1.2);
      case Sticker.anchor:
        path(
          'M0 -7V14M-9 -4H9M-14 3Q0 24 14 3M-14 3V9M14 3V9',
          null,
          4.2,
          _blue,
        );
        disc(0, -11, 5.5, _blue);
        disc(0, -11, 2, _paper);
    }
  }
}

abstract class ScenePainter extends CustomPainter {
  const ScenePainter();

  Rect get _view;
  double get aspect => _view.width / _view.height;
  void _draw(Canvas canvas);

  @override
  void paint(Canvas canvas, Size size) {
    final view = _view;
    canvas.save();
    canvas.scale(size.width / view.width, size.height / view.height);
    canvas.translate(-view.left, -view.top);
    canvas.clipRect(view);
    final paint = Paint()..color = _paper;
    canvas.drawRect(view, paint);
    _draw(canvas);
    canvas.drawRect(
      view.deflate(1.1),
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = _ink,
    );
    canvas.restore();
  }
}

class StationPainter extends ScenePainter {
  const StationPainter(this.scene, {this.detail});

  final StationScene scene;
  final Detail? detail;

  static const _poster = Rect.fromLTWH(0, 0, 360, 316);

  // Crop the evidence next to each answer so the picture need not stay in view.
  @override
  Rect get _view => switch (detail) {
    null => _poster,
    Detail.train => Rect.fromLTWH(scene.cabRight ? 25 : 181, 133, 154, 96),
    Detail.cab => Rect.fromLTWH(scene.cabRight ? 185 : 0, 102, 175, 112),
    Detail.locomotive => const Rect.fromLTWH(0, 94, 360, 137),
    Detail.window => Rect.fromLTWH(scene.cabRight ? 0 : 158, 109, 202, 56),
    Detail.baggage => const Rect.fromLTWH(80, 222, 262, 88),
    Detail.sign => const Rect.fromLTWH(0, 213, 106, 74),
    Detail.object => const Rect.fromLTWH(80, 222, 114, 88),
    Detail.sticker => const Rect.fromLTWH(222, 242, 92, 64),
    Detail.birds => const Rect.fromLTWH(106, 4, 150, 88),
    Detail.clock => const Rect.fromLTWH(238, 1, 122, 102),
  };

  @override
  void _draw(Canvas canvas) {
    final press = _Station(canvas, scene);
    switch (detail) {
      case null:
        press
          ..horizon()
          ..flock()
          ..clock()
          ..train()
          ..platform()
          ..sign()
          ..object()
          ..caseAndSticker();
      case Detail.train || Detail.cab || Detail.locomotive || Detail.window:
        press.train();
      case Detail.birds:
        press.flock();
      case Detail.clock:
        press.clock();
      case Detail.sign:
        press.sign();
      case Detail.object:
        press.object();
      case Detail.sticker:
        press.caseAndSticker();
      case Detail.baggage:
        press
          ..object()
          ..caseAndSticker();
    }
  }

  @override
  bool shouldRepaint(StationPainter oldDelegate) =>
      oldDelegate.scene != scene || oldDelegate.detail != detail;
}

class _Station extends _Press {
  _Station(super.canvas, this.scene);

  final StationScene scene;

  void horizon() {
    disc(60, 59, 49, _orange);
    screen('M12 52C24 68 64 77 106 75A49 49 0 0 1 12 52Z');
    path('M-3 23H17Q21 14 29 18Q38 3 53 24H72L67 29H-3', _paper, 1.6);
    path(
      'M-4 82L42 44L81 74L97 63L135 96L176 70L199 88L212 81L258 115L331 78L364 70V177H-4Z',
      _blue,
    );
    path(
      'M5 77L42 45L70 68L46 58L43 65L36 58L22 72L24 63Z M80 76L97 64L119 84L96 72L99 80L92 74Z M151 88L176 71L196 87L175 79L178 84L169 81Z',
      _paper,
      0,
    );
    screen('M-2 86L39 66L28 80L66 74L105 98L130 93L146 115H-2Z');
    path(
      'M-4 95L26 86L40 88L66 77L93 96L115 90L148 103L173 94L201 108L249 94L292 116L348 94L363 98V157H-4Z',
      _ink,
      0,
    );
    path('M280 138L310 108L327 119L365 101V174H280Z', _blue, 1.4);
    path('M317 126L352 111M336 125L365 112M344 130L365 121', null, 2, _paper);
  }

  void flock() {
    const positions = [
      (176.0, 31.0, 1.15, -.14),
      (218.0, 52.0, 1.0, .14),
      (129.0, 48.0, .92, .13),
      (235.0, 19.0, .9, -.2),
    ];
    for (var i = 0; i < scene.birds; i++) {
      final (x, y, scale, tilt) = positions[i];
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(tilt);
      canvas.scale(scale);
      path('M-20 -6Q-8 -8 0 1Q7 -9 20 -6Q8 -4 1 8H-1Q-7 -3 -20 -6Z', _ink, 1.4);
      canvas.restore();
    }
  }

  void clock() {
    box(299, 68, 13, 61, _ink);
    box(302, 70, 2, 55, _paper);
    disc(309, 56, 46, _ink);
    disc(305, 52, 45, _blue, 2.5);
    disc(305, 52, 39.5, _paper, 2);
    canvas.save();
    canvas.translate(305, 52);
    for (var i = 0; i < 12; i++) {
      if (i % 3 != 0) box(-1.3, -37, 2.6, 6, _ink);
      canvas.rotate(math.pi / 6);
    }
    type('12', 0, -30, 13, _ink);
    type('3', 31, 0, 13, _ink);
    type('6', 0, 30, 13, _ink);
    type('9', -31, 0, 13, _ink);
    canvas.save();
    canvas.rotate(math.pi / 6 * (scene.hour + scene.minute / 60));
    path('M-2.6 2V-11L0 -20L2.6 -11V2Z', _ink, 0);
    canvas.restore();
    canvas.rotate(math.pi / 30 * scene.minute);
    path('M0 5V-23', null, 3.2);
    disc(0, 0, 4, _orange, 1.8);
    canvas.restore();
  }

  void train() {
    final color = scene.blue ? _blue : _orange;
    canvas.save();
    if (!scene.cabRight) {
      canvas.translate(360, 0);
      canvas.scale(-1, 1);
    }
    // Bogies, wheel rims and the long, low fairing of the locomotive.
    box(-3, 210, 334, 13, _ink);
    for (final x in const [20.0, 59.0, 222.0, 261.0, 300.0]) {
      disc(x, 208, 17, _ink);
      disc(x, 208, 12, _paper);
      disc(x, 208, 9.5, _ink);
      disc(x, 208, 4, _paper);
    }
    box(121, 100, 67, 11, _ink, 3);
    box(127, 102, 48, 2, _paper);
    path(
      'M-3 106H221C255 106 265 117 287 139L322 150Q345 158 345 177V196L328 209H-3Z',
      color,
      3,
    );
    path('M-3 107H222C245 107 260 112 273 126L239 117H-3Z', _paper, 1.8);
    path('M213 116H248Q266 116 286 139L309 147L291 154H214Z', _ink);
    path(
      'M220 121H246L256 147H220Z M254 122Q266 124 282 142L296 147H263Z',
      _paper,
      0,
    );
    path(
      'M230 121H242L222 147H220V135Z M261 126L263 128L258 141L256 137Z',
      _blue,
      0,
    );
    for (var i = 0; i < 4; i++) {
      final x = 5.0 + i * 49;
      box(x, 122, 41, 28, _ink, 5, 1.6);
      box(x + 4, 126, 32, 19, _paper, 2);
      canvas.save();
      canvas.translate(x, 0);
      if (scene.curtain == (scene.cabRight ? i : 3 - i)) {
        box(4, 126, 32, 19, _orange, 2);
        path('M5 139H35M20 140V144', null, 2);
      } else {
        path('M6 145L20 126H28L14 145Z M19 145L32 126H35L22 145Z', _blue, 0);
      }
      canvas.restore();
    }
    path('M202 116V202M207 116V202M-3 155H202M-3 202H303L345 188', null, 1.6);
    path(
      'M-3 167H217Q240 167 268 174L345 169V180L268 186Q235 179 217 179H-3Z',
      _paper,
      1.6,
    );
    screen('M215 185Q270 203 344 180V195L326 207H215Z');
    path('M224 191H255M224 195H255M224 199H255M271 196L300 192', null, 2.2);
    path('M306 158H333L340 163V174L316 173Z', _ink);
    disc(332, 165, 9.5, _paper, 2.6);
    disc(332, 165, 5, _orange);
    box(320, 192, 31, 8, _ink, 2);
    box(324, 193, 21, 2, _paper);
    canvas.restore();

    final x = scene.cabRight ? 102.0 : 258.0;
    box(x - 64, 158, 128, 38, _ink, 4);
    box(x - 61, 161, 122, 32, _paper, 2);
    box(x - 59, 163, 118, 28, _ink, 1);
    type(scene.train.toUpperCase(), x, 176, 21, _paper);
  }

  void platform() {
    box(0, 223, 360, 5, _ink);
    box(0, 228, 360, 5, _orange);
    path(
      'M0 233H360M0 236H360M52 237L-5 269M103 237L-5 310M175 237L90 317M260 237L221 317M339 237L331 317M0 269H360M0 308H360',
      null,
      1.4,
    );
    path(
      'M32 281H61L101 317H65Z M97 294H170L195 306H117Z M205 294L340 295L360 311H236Z',
      _ink,
      0,
    );
    screen('M26 271H90L159 311H114Z');
  }

  void sign() {
    box(39, 266, 13, 52, _ink);
    box(41, 270, 3, 48, _paper);
    box(15, 224, 67, 53, _ink, 5);
    box(11, 219, 67, 53, _blue, 5, 2.6);
    box(15, 223, 59, 45, _paper, 2);
    box(17, 225, 55, 41, _blue, 1);
    type('${scene.number}', 44.5, 244, 36, _paper);
  }

  void object() {
    canvas.save();
    canvas.translate(136, 295);
    switch (scene.luggage) {
      case Luggage.camera:
        box(-29, -50, 16, 8, _orange, 2, 2);
        path('M-17 -40L-11 -54H13L20 -40Z', _ink);
        box(-37, -43, 74, 44, _ink, 5, 2);
        box(-36, -41, 72, 12, _paper, 3);
        box(-32, -25, 16, 21, _blue, 2);
        box(21, -25, 12, 21, _blue, 2);
        disc(1, -21, 22, _paper, 2);
        disc(1, -21, 17, _ink);
        disc(1, -21, 12, _blue);
        disc(1, -21, 8, _ink);
        disc(-5, -27, 4.5, _paper);
        disc(27, -35, 3, _orange, 1.5);
      case Luggage.hat:
        path(
          'M-47 -12C-43 -27 43 -28 47 -12C50 3 -45 8 -47 -12Z',
          _orange,
          2.4,
        );
        path(
          'M-31 -16L-25 -45Q-23 -52 -12 -48L3 -44L18 -48Q25 -49 27 -40L31 -16Q12 -6 -31 -16Z',
          _orange,
          2.4,
        );
        screen('M10 -44L24 -45L29 -16L-4 -14Z');
        path('M-29 -28Q-7 -19 29 -28L31 -16Q0 -7 -31 -16Z', _ink);
        path('M-16 -42L-1 -39', null, 2.8, _paper);
      case Luggage.parcel:
        path('M-37 -45L-20 -55H37V-11L21 0H-37Z', _orange, 2.4);
        path('M-37 -45H21L37 -55 M21 -45V0', null);
        screen('M23 -44L36 -53V-12L23 -2Z');
        path('M-11 0V-45L4 -55M-37 -23H21L37 -33', null, 4.5, _paper);
        path(
          'M-12 -49C-46 -54 -24 -78 -12 -49C-2 -78 19 -57 -12 -49ZM-12 -49L-27 -39M-12 -49L2 -37',
          null,
          3.4,
        );
        box(2, -40, 13, 11, _paper, 1, 1.4);
      case Luggage.thermos:
        path('M16 -47Q39 -53 32 -27Q29 -17 15 -13', null, 6);
        box(-14, -66, 28, 17, _ink, 4);
        box(-19, -53, 38, 54, _orange, 7, 2.5);
        box(-18, -70, 36, 16, _blue, 4, 2.5);
        box(-14, -67, 6, 9, _paper, 1);
        box(-19, -36, 38, 12, _paper, 0, 2);
        box(-18, -8, 36, 8, _ink, 2);
        path('M-11 -48V-40M-11 -20V-12', null, 3, _paper);
    }
    canvas.restore();
  }

  void caseAndSticker() {
    path('M249 250V236Q249 229 256 229H279Q286 229 286 237V250', null, 7);
    path('M252 233H281', null, 1.5, _paper);
    box(204, 247, 136, 60, _ink, 9);
    box(199, 242, 136, 60, _orange, 9, 2.6);
    screen('M202 278Q273 300 334 264V296L328 300H208L202 295Z');
    path('M201 255H333 M201 260H333', null, 1.6);
    for (final x in const [219.0, 305.0]) {
      box(x, 242, 11, 60, _ink);
      box(x - 2, 253, 15, 13, _paper, 2, 2);
      box(x + 2, 256, 7, 7, _ink, 1);
      disc(x + 5.5, 274, 1.5, _paper);
    }
    path(
      'M200 258L216 242H207Q200 242 200 250ZM334 258L318 242H327Q334 242 334 250ZM200 286L216 302H207Q200 302 200 294ZM334 286L318 302H327Q334 302 334 294Z',
      _ink,
      1,
    );
    canvas.save();
    canvas.translate(267, 273);
    canvas.rotate(-.16);
    emblem(scene.sticker);
    canvas.restore();
  }
}

// A roll of film records decisions, not correctness. It has no scene data.
class FilmPainter extends CustomPainter {
  const FilmPainter(this.index, this.total);

  final int index;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 360, size.height / 100);
    final p = _Press(canvas);
    canvas.translate(3, 11);
    canvas.rotate(-.04);
    p.box(55, 18, 296, 63, _ink, 2);
    for (var x = 83.0; x < 345; x += 11) {
      p.box(x, 21, 6, 5, _paper, 1);
      p.box(x, 73, 6, 5, _paper, 1);
    }
    final width = 266 / total;
    for (var i = 0; i < total; i++) {
      final x = 81 + width * i;
      p.box(
        x,
        29,
        width - 4,
        41,
        i < index
            ? _blue
            : i == index
            ? _orange
            : _paper,
      );
      p.type(
        '${i + 1}',
        x + (width - 4) / 2,
        49,
        24,
        i < index ? _paper : _ink,
      );
    }
    p.box(15, -3, 32, 14, _ink, 3);
    p.box(5, 8, 70, 75, _orange, 4, 2.5);
    p.screen('M33 8H74V83H33Q57 54 33 8Z');
    p.box(0, 3, 79, 10, _ink, 3);
    p.box(0, 79, 79, 10, _ink, 3);
    p.box(64, 11, 10, 70, _ink);
    p.box(10, 14, 7, 64, _paper);
    p.box(5, 26, 59, 37, _blue, 0, 2);
    p.path('M12 55L29 34M25 55L42 34M38 55L55 34', null, 6, _paper);
    canvas.restore();
  }

  @override
  bool shouldRepaint(FilmPainter oldDelegate) =>
      oldDelegate.index != index || oldDelegate.total != total;
}
