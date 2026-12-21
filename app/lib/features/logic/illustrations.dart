part of 'logic.dart';

const _black = InkColors.ink;
const _blue = InkColors.blue;
const _paper = InkColors.cream;
const _orange = InkColors.orange;

class _Plate extends CustomPainter {
  _Plate(this.scene, this.reveal, this.selected);

  final _Scene scene;
  final bool reveal;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 324, size.height / 132);
    final pen = _Press(canvas, reveal, selected);
    pen.grid();
    switch (scene) {
      case _Scene.coffee:
        pen.three(pen.coffee);
      case _Scene.beacon:
        pen.beacon();
      case _Scene.post:
        pen.three(pen.post);
      case _Scene.garden:
        pen.garden();
      case _Scene.tide:
        pen.three(pen.tide);
      case _Scene.news:
        pen.news();
      case _Scene.routes:
        pen.three(pen.tram);
      case _Scene.tins:
        pen.three(pen.tin);
      case _Scene.clocks:
        pen.three(pen.clock);
      case _Scene.tokens:
        pen.tokens();
      case _Scene.boats:
        pen.boats();
      case _Scene.radar:
        pen.radar();
      case _Scene.film:
        pen.three(pen.film);
      case _Scene.targets:
        pen.targets();
      case _Scene.rails:
        pen.rails();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Plate oldDelegate) =>
      oldDelegate.scene != scene ||
      oldDelegate.selected != selected ||
      oldDelegate.reveal != reveal;
}

// All plates use the same print scale. Path strings are fixed artwork, never
// generated from the current answer. Only parse the plates the reader opens.
class _Press {
  _Press(this.canvas, this.reveal, this.selected);

  final Canvas canvas;
  final bool reveal;
  final int? selected;
  final _ink = Paint();
  final _edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round;
  static final _cuts = <String, Path>{};
  static final _screen = Float32List.fromList([
    for (var y = -24; y <= 24; y++)
      for (var x = -24; x <= 24; x++) ...[x * 4.0, y * 4.0],
  ]);
  static final _dot = Paint()
    ..color = _black
    ..strokeWidth = 1.65
    ..strokeCap = StrokeCap.round;

  Paint edge(double width, [Color color = _black]) => _edge
    ..strokeWidth = width
    ..color = color;

  void line(
    double x,
    double y,
    double x2,
    double y2, [
    double width = 2,
    Color color = _black,
  ]) => canvas.drawLine(Offset(x, y), Offset(x2, y2), edge(width, color));

  void disc(
    double x,
    double y,
    double radius,
    Color fill, [
    double stroke = 2,
  ]) {
    final center = Offset(x, y);
    canvas.drawCircle(center, radius, _ink..color = fill);
    if (stroke > 0) canvas.drawCircle(center, radius, edge(stroke));
  }

  void cut(
    String data,
    Color? color, {
    double stroke = 2,
    Color outline = _black,
    bool shadow = false,
    bool dots = false,
  }) {
    final path = _cuts[data] ??= parseSvgPathData(data);
    if (shadow) {
      canvas.save();
      canvas.translate(3, 4);
      canvas.drawPath(path, _ink..color = _black);
      canvas.restore();
    }
    if (color != null) canvas.drawPath(path, _ink..color = color);
    if (dots) {
      canvas.save();
      canvas.clipPath(path);
      canvas.rotate(math.pi * 25 / 180);
      canvas.drawRawPoints(PointMode.points, _screen, _dot);
      canvas.restore();
    }
    if (stroke > 0) canvas.drawPath(path, edge(stroke, outline));
  }

  void grid() {
    final tint = (reveal ? _black : _blue).withValues(alpha: .14);
    for (var x = 0.0; x <= 324; x += 18) {
      line(x, 0, x, 132, .75, tint);
    }
    for (var y = 12.0; y <= 120; y += 18) {
      line(0, y, 324, y, .75, tint);
    }
  }

  void three(void Function(int) draw) {
    for (var i = 0; i < 3; i++) {
      canvas.save();
      canvas.translate(54.0 + 108 * i, 66);
      if (selected == i) {
        disc(0, 0, 48, reveal ? _blue : _orange, 0);
        cut('M-29 54H-7L0 61L7 54H29', null, stroke: 3);
      }
      draw(i);
      canvas.restore();
    }
  }

  void coffee(int i) {
    switch (i) {
      case 0:
        canvas.rotate(-.11);
        cut('M-41 27H41Q36 38 0 38T-41 27Z', _paper, shadow: true);
        cut('M22-15H34C54-15 44 14 22 13V6C36 5 41-9 31-9H22Z', _paper);
        cut('M-30-19H29Q29 19 13 27H-13Q-30 20-30-19Z', _paper, shadow: true);
        cut('M-30-19C-30-27 29-27 29-19C29-11-30-11-30-19Z', _black);
        cut(
          'M-16-13Q-16 17-5 25H-13Q-28 15-29-14Z',
          null,
          stroke: 0,
          dots: true,
        );
        cut(
          'M-11-28C-22-39-5-40-14-50M5-29C-3-37 12-39 6-48',
          null,
          outline: _blue,
          stroke: 3,
        );
        disc(7, 5, 9, _orange);
      case 1:
        cut(
          'M-43 38V-21L-24-36L-7-21V38ZM12 38V-7L30-22L43-7V38Z',
          _paper,
          shadow: true,
          dots: true,
        );
        cut('M-17 38V-43H18V38Z', _paper, shadow: true);
        cut('M-21-46H22V-39H-21ZM-6 38V19H7V38Z', _orange);
        for (var y = -32.0; y <= 9; y += 13) {
          line(-10, y, -10, y + 7, 6, _blue);
          line(2, y, 2, y + 7, 8, _blue);
        }
        line(-48, 40, 48, 40, 3);
      case 2:
        cut('M-36 35V-32H36V35Z', _paper, shadow: true);
        cut('M-29 35V-4H-10V35ZM-3-4H29V20H-3Z', _blue);
        cut('M3 11L13 1M9 13L20 2M-22 13V19', null, outline: _paper);
        cut(
          'M-44-13L-35-37H35L44-13Q37 1 29-13Q22 1 15-13Q7 1 0-13Q-7 1-15-13Q-22 1-29-13Q-37 1-44-13Z',
          _paper,
        );
        cut(
          'M-29-13L-23-37H-12L-15-13Q-22 1-29-13ZM0-13V-37H12L15-13Q7 1 0-13ZM29-13L23-37H35L44-13Q37 1 29-13Z',
          _orange,
        );
        line(-43, 38, 45, 38, 3);
    }
  }

  void ship(Color color, {bool sail = false}) {
    cut('M-33 10H33L21 23H-21Z', color, shadow: true);
    if (sail) {
      cut('M-4-31L-30 5H-4ZM1-22V5H24Z', _paper);
      line(-4, -32, -4, 10, 2.5);
    } else {
      cut('M-21 10V-5H22V10ZM-12-5V-17H13V-5Z', _paper);
      cut('M-6-17V-28H4V-17Z', _orange);
      for (var x = -14.0; x <= 16; x += 10) {
        disc(x, 2, 2.8, _blue, 0);
      }
    }
    line(-31, 29, 34, 29, 2, _blue);
  }

  void beacon() {
    canvas.save();
    canvas.translate(76, reveal ? 39 : 69);
    ship(_blue);
    canvas.restore();
    if (reveal) {
      canvas.save();
      canvas.translate(76, 93);
      cut(
        'M-9 10C-9-1-18-1-18-13A18 18 0 0 1 18-13C18-1 9-1 9 10Z',
        _paper,
        shadow: true,
      );
      cut('M-8 10H8V19H-8ZM-3 19H3V23H-3Z', _blue);
      cut('M-4 9L-8-7L0-3L8-7L4 9', null);
      canvas.restore();
      cut('M112 42H132L161 68M112 100H132L161 68', null, stroke: 2.5);
    } else {
      line(117, 68, 161, 68, 2.5);
    }
    cut('M160 68H206M194 58L206 68L194 78', null, stroke: 3);
    canvas.save();
    canvas.translate(250, 69);
    cut(
      'M-15-30L-90-58V-25L-15-22ZM15-30L67-52V-26L15-22Z',
      reveal ? _paper : _orange,
      stroke: 1.4,
    );
    cut('M-12-19H12L23 43H-23Z', _paper, shadow: true);
    cut('M-14-7L-17 11L15-3L12-18ZM-20 27L-23 43L20 24L18 9Z', _blue);
    cut('M-13-19V-38H13V-19Z', _paper);
    cut('M-18-38L0-53L18-38ZM-19-19H19V-14H-19Z', _black);
    disc(0, -28, 6, _orange);
    cut('M-60 48L-38 35L-16 42L-10 34L14 38L34 31L62 48Z', _paper, dots: true);
    canvas.restore();
  }

  void post(int i) {
    canvas.rotate(i == 1 ? .12 : -.13);
    cut('M-42-29H42V29H-42Z', _paper, shadow: true);
    cut('M-42 29L-8 0H8L42 29Z', _paper, dots: true);
    cut('M-42-29H42L5 5Q0 10-5 5Z', _paper);
    if (i != 1) {
      cut('M-35-23H-13M-29-18H-19', null, stroke: 3, outline: _blue);
    }
    if (i == 0 && !reveal) {
      cut('M-11-5H11V17H-11Z', _orange);
    } else {
      disc(0, 6, 12, _orange);
    }
    cut('M-6 6H6M-3 2H3M-3 10H3', null, stroke: 1.6);
  }

  void garden() {
    if (!reveal) {
      three((i) => plant(sun: i == 1, fed: i != 2));
      return;
    }
    for (final x in [81.0, 243.0]) {
      canvas.save();
      canvas.translate(x, 66);
      plant(sun: true, fed: x > 162);
      canvas.restore();
    }
    cut(
      'M142 68H182M149 61L142 68L149 75M175 61L182 68L175 75',
      null,
      stroke: 2.5,
    );
  }

  void plant({required bool sun, required bool fed}) {
    if (sun) {
      canvas.save();
      canvas.translate(16, -39);
      disc(0, 0, 11, reveal ? _paper : _orange);
      for (var i = 0; i < 8; i++) {
        line(0, 14, 0, 20);
        canvas.rotate(math.pi / 4);
      }
      canvas.restore();
    } else {
      cut(
        'M-29-33Q-29-43-18-44C-14-62 7-61 12-48Q29-50 30-33Z',
        _paper,
        shadow: true,
        dots: true,
      );
    }
    cut('M0 13Q-3-11-14-20M-2 0L18-9', null, stroke: 3);
    cut('M-3-4Q-27 3-32-22Q-8-24-3-4ZM-1 4Q6-19 31-15Q26 9-1 4Z', _blue);
    cut('M-22 10H22L17 43H-17Z', _paper, shadow: true);
    cut('M-25 6H25V15H-25Z', _paper);
    if (fed) cut('M-8 29H8M0 21V37', null, stroke: 4, outline: _blue);
  }

  void tide(int i) {
    final steps = const [2, 1, 4][i];
    double rung(int index) => -18.0 + 11 * index;
    final water = rung(steps - 1) + 5.5;
    if (!reveal) canvas.rotate((i - 1) * .075);
    cut('M-42-49H42V48H-42Z', _paper, shadow: true);
    cut('M-36-43H36V36H-36Z', _paper, dots: true, stroke: 1);
    disc(20, -29, 9, _orange);
    cut('M-36-28H4V-20H-36Z', _black);
    cut('M-26-20H-17V34H-26Z', _paper);
    cut(
      'M-6 34V-31Q-6-40 1-40T8-31V-20M15 34V-31Q15-40 22-40T29-31V-20',
      null,
      stroke: 3,
    );
    for (var step = 0; step < steps; step++) {
      final y = rung(step);
      line(-6, y, 15, y, 4);
      if (reveal) disc(25, y, 3.2, _orange, 1);
    }
    canvas.drawRect(Rect.fromLTRB(-36, water, 36, 36), _ink..color = _blue);
    line(-36, water, 36, water);
    line(-29, water + 4, -12, water + 4, 1.5, _paper);
    line(6, water + 3, 24, water + 3, 1.5, _paper);
  }

  void news() {
    three((i) {
      switch (i) {
        case 0:
          line(-30, -16, 25, -51, 3);
          disc(25, -51, 3, _orange);
          cut('M-39-21H38V31H-39Z', _paper, shadow: true);
          cut('M-32-14H31V-4H-32Z', _blue);
          line(6, -13, 6, -5, 3, _paper);
          disc(19, 13, 10, _orange);
          for (var y = 4.0; y < 24; y += 6) {
            line(-30, y, 1, y, 3);
          }
        case 1:
          canvas.rotate(.1);
          cut('M-33-39H33V39H-33Z', _paper, shadow: true);
          cut('M-26-31H26V-20H-26Z', _black);
          cut('M-26-12H-2V11H-26Z', _blue, dots: true);
          cut('M-17-10L-23 1H-15L-19 9L-6-3H-14L-9-10Z', _paper, stroke: 0);
          for (var y = -11.0; y < 33; y += 7) {
            line(y < 13 ? 5 : -26, y, 26, y, 2.5);
          }
        case 2:
          cut('M-12 21H12L18 35H-18Z', _paper);
          cut('M-39-32H39V23H-39Z', _paper, shadow: true);
          cut('M-32-25H32V14H-32Z', _blue);
          cut('M-27-19H-6V9H-27Z', _paper, dots: true);
          cut('M0-17H25M0-8H25M0 1H17', null, outline: _paper, stroke: 3);
          line(-24, 36, 24, 36, 4);
      }
    });
    if (reveal) {
      for (final x in [108.0, 216.0]) {
        disc(x, 66, 14, _blue);
        line(x - 9, 66, x + 7, 66, 2.5, _paper);
        line(x, 59, x + 7, 66, 2.5, _paper);
        line(x, 73, x + 7, 66, 2.5, _paper);
      }
    }
  }

  void tram(int i) {
    if (reveal) {
      final wait = const [4, 9, 1][i];
      final total = const [16, 14, 17][i];
      final top = 43.0 - total * 5;
      final split = 43.0 - wait * 5;
      canvas.drawRect(Rect.fromLTRB(-16, top, 16, split), _ink..color = _paper);
      canvas.drawRect(Rect.fromLTRB(-16, split, 16, 43), _ink..color = _black);
      canvas.drawRect(Rect.fromLTRB(-16, top, 16, 43), edge(2));
      for (var y = 38.0; y > top; y -= 5) {
        line(-16, y, 16, y, 1);
      }
      for (var x = -46.0; x <= 38; x += 12) {
        line(x, -32, x + 8, -32, 3);
      }
      return;
    }
    cut(
      'M-34-51H34M0-27L-16-40L0-51L16-40L0-27M-17 31L-34 51M17 31L34 51',
      null,
      stroke: 2.5,
    );
    cut('M-31-16Q-31-28 0-28T31-16V34H-31Z', _paper, shadow: true);
    cut('M-26-11H26V10H-26Z', _blue);
    cut('M-19 4L-9-6M11 4L21-6', null, outline: _paper);
    line(0, -11, 0, 10, 3);
    line(-12, -18, 12, -18, 4);
    cut('M-31 16H31V31H-31Z', _orange);
    for (final x in [-20.0, 20.0]) {
      disc(x, 23, 4.5, _paper);
    }
    for (var j = 0; j <= i; j++) {
      disc((j * 2 - i) * 5.0, 23, 2.5, _black, 0);
    }
    line(-26, 43, 26, 43, 3);
  }

  void tin(int i) {
    canvas.rotate((i - 1) * .17);
    cut(
      'M-29-34H29V34C29 46-29 46-29 34V2L-15-6L-29-14Z',
      _paper,
      shadow: true,
      dots: true,
    );
    cut('M-29-21Q0-13 29-21V21Q0 29-29 21V2L-15-6L-29-14Z', _blue);
    cut('M-29-34C-29-46 29-46 29-34C29-22-29-22-29-34Z', _paper);
    cut('M-19-34Q-5-40 16-35M-29 30Q0 38 29 30', null, stroke: 1.5);
    cut('M-15-6L-5-8M-15-6L-9 4', null, outline: _paper);
    disc(9, 3, 11, _orange);
    cut('M8-7Q13-16 21-12Q16-5 8-7Z', _paper, stroke: 1.4);
  }

  void clock(int i) {
    final minute = switch (i) {
      0 => -2,
      1 => reveal ? 1 : 3,
      _ => 4,
    };
    disc(3, 4, 40, _black);
    disc(0, 0, 39, _paper, 3);
    for (var tick = 0; tick < 60; tick++) {
      line(0, -36, 0, tick % 5 == 0 ? -29 : -33, tick % 5 == 0 ? 2 : 1);
      canvas.rotate(math.pi / 30);
    }
    canvas.rotate(minute * math.pi / 360);
    line(0, 4, 0, -19, 5);
    canvas.rotate(minute * 11 * math.pi / 360);
    line(0, 7, 0, -31, 3, _blue);
    disc(0, 0, 4, _orange, 1.5);
  }

  void tokens() {
    canvas.save();
    canvas.translate(217, 67);
    cut(
      'M-36-38L-52-54L-19-48L-2-59L17-48L47-55L35-38C80 23 62 52 33 52H-33C-72 50-67 1-36-38Z',
      _paper,
      shadow: true,
      dots: true,
    );
    cut('M-39-40H38V-33H-39Z', _blue);
    cut('M36-38Q62-38 62-13M36-38Q65-50 70-32', null, stroke: 3);
    canvas.restore();
    for (var i = 0; i < 5; i++) {
      canvas.save();
      canvas.translate(
        i == 0
            ? 73
            : i.isOdd
            ? 197
            : 237,
        i == 0
            ? 72
            : i < 3
            ? 55
            : 94,
      );
      if (reveal && i == 0) {
        for (var j = 0; j < 12; j++) {
          canvas.drawArc(
            const Rect.fromLTWH(-17, -17, 34, 34),
            math.pi * j / 6,
            .32,
            false,
            edge(2),
          );
        }
      } else {
        final blue = i < 3;
        disc(2, 2, 17, _black);
        disc(0, 0, 17, blue ? _blue : _orange);
        if (blue) {
          cut(
            'M0-11L3-4L11-3L5 2L7 10L0 6L-7 10L-5 2L-11-3L-3-4Z',
            _paper,
            stroke: 0,
          );
        } else {
          line(-7, 7, 7, -7, 5);
        }
      }
      canvas.restore();
    }
  }

  void boats() {
    if (reveal) {
      cut('M5 24H319V40H5Z', _paper, shadow: true, dots: true);
    }
    final order = reveal ? const [3, 0, 2, 1] : const [0, 1, 2, 3];
    for (var i = 0; i < 4; i++) {
      canvas.save();
      canvas.translate(40.5 + 81 * i, reveal ? 84 : 69);
      final boat = order[i];
      if (reveal) {
        line(-21, 12, -32, -53, 1.5);
        disc(-32, -53, 4, _black);
      }
      ship(
        boat.isEven
            ? _blue
            : reveal
            ? _paper
            : _orange,
        sail: boat > 1,
      );
      canvas.restore();
    }
  }

  void radar() {
    for (var i = 0; i < 2; i++) {
      canvas.save();
      canvas.translate(i == 0 ? 81 : 243, 65);
      disc(4, 4, 53, _black);
      disc(0, 0, 53, _paper);
      disc(0, 0, 48, _blue, 1);
      cut('M0 0L-38-29A48 48 0 0 1 8-47Z', _paper, dots: true, stroke: 1);
      for (final r in [16.0, 32.0]) {
        canvas.drawCircle(Offset.zero, r, edge(1, _black));
      }
      line(-48, 0, 48, 0, 1);
      line(0, -48, 0, 48, 1);
      for (final p
          in i == 0
              ? const [
                  Offset(-31, 9),
                  Offset(-14, -21),
                  Offset(17, 13),
                  Offset(26, -17),
                ]
              : const [
                  Offset(-31, 13),
                  Offset(10, -10),
                  Offset(20, 25),
                  Offset(28, -21),
                  Offset(-12, 33),
                  Offset(-15, -18),
                ]) {
        disc(p.dx, p.dy, 5.5, i == 0 ? _orange : _paper, 1.5);
      }
      canvas.restore();
    }
    if (reveal) cut('M151 65H173M162 54V76', null, stroke: 4);
  }

  void film(int i) {
    canvas.rotate(i == 1 ? .08 : -.09);
    disc(3, 7, 40, _black);
    disc(0, 3, 40, _blue);
    disc(0, -2, 40, _paper);
    disc(0, -2, 34, _paper, 1);
    if (reveal && selected == i) {
      disc(0, -2, 31, _black);
      disc(0, -2, 24, _paper, 0);
      disc(0, -2, 6, _orange);
      canvas.translate(0, -2);
      for (var j = 0; j < 5; j++) {
        disc(0, -15, 5.5, _black, 0);
        canvas.rotate(math.pi * 2 / 5);
      }
    } else {
      cut('M-26-18H27V13H-26Z', _orange, shadow: true);
      cut('M-18-9H18M-18-2H18M-18 5H3', null, stroke: 2.5);
    }
  }

  void targets() {
    for (var i = 0; i < 2; i++) {
      canvas.save();
      canvas.translate(i == 0 ? 81 : 243, 64);
      if (reveal) {
        final hits = i == 0 ? 11 : 13;
        for (var j = 0; j < 20; j++) {
          final x = (j % 5 - 2) * 25.0;
          final y = (j ~/ 5 - 1.5) * 26;
          disc(x, y, 10, _paper);
          if (j < hits) disc(x, y, 6, _blue, 0);
        }
      } else {
        if (i == 1) canvas.scale(.65);
        cut('M-37 58L-12 0H12L37 58H29L0 9L-29 58Z', _paper);
        disc(3, -1, 44, _black);
        disc(0, -5, 44, _paper);
        disc(0, -5, 33, _blue);
        disc(0, -5, 22, _paper);
        disc(0, -5, 11, _orange);
        cut(
          'M0-5L52-40M36-30L41-44L60-56L55-42L70-39L51-27Z',
          _orange,
          stroke: 2.5,
        );
      }
      canvas.restore();
    }
  }

  void rails() {
    const trunk = 'M162 15V25L270 59V107';
    const west = 'M162 25L97 46L54 69V107M97 46L130 70L54 94';
    const center = 'M130 70L162 90V107';
    for (final path in [trunk, west, center]) {
      cut(path, null, stroke: 10);
      cut(path, null, stroke: 6, outline: _paper);
    }
    if (reveal) cut(trunk, null, stroke: 5, outline: _blue);
    cut('M144 2H180L175 13H149Z', reveal ? _paper : _orange);
    disc(153, 15, 3, _black);
    disc(171, 15, 3, _black);
    for (final fork in const [
      Offset(162, 25),
      Offset(97, 46),
      Offset(130, 70),
    ]) {
      disc(fork.dx, fork.dy, 7, _paper);
      disc(fork.dx, fork.dy, 3, _black, 0);
    }
    for (var i = 0; i < 3; i++) {
      canvas.save();
      canvas.translate(54.0 + 108 * i, 110);
      cut(
        'M-26-8H26V9H-26Z',
        selected == i ? (reveal ? _blue : _orange) : _paper,
        shadow: true,
      );
      cut(
        'M-21 7L-12-6M-8 7L1-6M5 7L14-6',
        null,
        stroke: 6,
        outline: selected == i && reveal ? _paper : _black,
      );
      canvas.restore();
    }
  }
}
