import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:path_drawing/path_drawing.dart';

import '../../design/halftone.dart';
import '../../design/palette.dart';
import '../../design/print.dart';
import 'album.dart';

const _ink = InkColors.ink;
const _paper = InkColors.cream;
const _orange = InkColors.orange;
const _blue = InkColors.blue;
const _field = Rect.fromLTWH(0, 0, 100, 100);

final _fill = Paint();
final _pen = Paint()
  ..style = PaintingStyle.stroke
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

// Only the fixed engraving plates below are parsed, never a seed or a size.
final _plates = <String, Path>{};
Path _plate(String data) =>
    _plates.putIfAbsent(data, () => parseSvgPathData(data));

final _screens = {
  for (final ink in const [_ink, _paper, _orange, _blue])
    ink: halftone(
      ink: ink,
      origin: const Offset(50, 50),
      pitch: const Offset(3.6, 1.7).distance,
      angle: math.atan2(1.7, 3.6),
    ),
};

class StampArt extends CustomPainter {
  const StampArt(this.stamp, this.number);

  final Stamp stamp;
  final int number;

  // A single, immutable sheet for the lifetime of the web app. Load it before
  // showing the cover: decoding a replacement on demand would reveal the answer.
  static ui.Image? _sheet;
  static final _filter = Paint()..filterQuality = FilterQuality.low;
  // 60 prints in one 2048 × 2048 texture, 16 MiB decoded as RGBA.
  static const columns = 8;
  static const side = 256;
  static Rect cell(Stamp stamp) {
    final index =
        stamp.motif.index * 4 + (stamp.large ? 2 : 0) + (stamp.small ? 1 : 0);
    return Rect.fromLTWH(
      (index % columns) * side.toDouble(),
      (index ~/ columns) * side.toDouble(),
      side.toDouble(),
      side.toDouble(),
    );
  }

  static Future<void> loadSheet() async {
    _sheet = await loadPrint('assets/stamps.webp');
  }

  static final _paperEdge = _perforate();
  static Path _perforate() {
    final edge = _field.inflate(6);
    final holes = Path();
    for (var i = edge.left + 4; i < edge.right; i += 8) {
      for (final side in [edge.left, edge.right]) {
        holes.addOval(Rect.fromCircle(center: Offset(i, side), radius: 2.4));
        holes.addOval(Rect.fromCircle(center: Offset(side, i), radius: 2.4));
      }
    }
    return Path.combine(PathOperation.difference, Path()..addRect(edge), holes);
  }

  // Small reversed numerals cut into the same corner on every sheet.
  static const _numbers = [
    'M6 85L10 82V96M6 96H14',
    'M5 86Q5 82 9 82Q14 82 13 87L5 96H14',
    'M5 82H13L8 88Q14 88 13 93Q12 98 5 95',
    'M12 96V82L4 92H15',
    'M13 82H6L5 89Q14 86 13 93Q12 98 5 95',
    'M12 82Q5 83 5 92A4 4 0 1 0 13 92A4 4 0 1 0 5 92',
    'M5 82H14L7 96',
    'M9 88A3 3 0 1 0 9 82A3 3 0 1 0 9 88A4 4 0 1 0 9 96A4 4 0 1 0 9 88',
    'M6 96Q13 95 13 86A4 4 0 1 0 5 86A4 4 0 1 0 13 86',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final sheet = _sheet;
    if (sheet == null) {
      paintPrint(canvas, size);
    } else {
      canvas.drawImageRect(sheet, cell(stamp), Offset.zero & size, _filter);
    }
    // Positions change on every sheet, independently of the illustration.
    canvas.save();
    canvas.scale(size.width / 124);
    canvas.translate(11, 11);
    canvas.line(_numbers[number - 1], _paper, 2.8);
    canvas.restore();
  }

  /// Native vector print and source of the web artwork in tool/render_stamps.dart.
  void paintPrint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 124);
    canvas.translate(11, 11);
    canvas.save();
    canvas.translate(2.2, 2.8);
    canvas.drawPath(_paperEdge, _fill..color = _ink);
    canvas.restore();
    canvas.drawPath(_paperEdge, _fill..color = _paper);
    canvas.drawPath(_paperEdge, _stroke(_ink, 1.35));
    canvas.clipRect(_field);
    switch (stamp.motif) {
      case Motif.lighthouse:
        canvas.lighthouse(stamp);
      case Motif.yacht:
        canvas.yacht(stamp);
      case Motif.balloon:
        canvas.balloon(stamp);
      case Motif.mill:
        canvas.mill(stamp);
      case Motif.rocket:
        canvas.rocket(stamp);
      case Motif.train:
        canvas.train(stamp);
      case Motif.whale:
        canvas.whale(stamp);
      case Motif.saturn:
        canvas.saturn(stamp);
      case Motif.mountains:
        canvas.mountains(stamp);
      case Motif.satellite:
        canvas.satellite(stamp);
      case Motif.volcano:
        canvas.volcano(stamp);
      case Motif.tent:
        canvas.tent(stamp);
      case Motif.castle:
        canvas.castle(stamp);
      case Motif.camera:
        canvas.camera(stamp);
      case Motif.owl:
        canvas.owl(stamp);
    }
    canvas.shape('M0 78H19V102H0Z', _ink, edge: _paper);
    canvas.drawRect(_field, _stroke(_ink, 3.4));
    canvas.restore();
  }

  @override
  bool shouldRepaint(StampArt oldDelegate) =>
      stamp != oldDelegate.stamp || number != oldDelegate.number;
}

Paint _stroke(Color color, double width) => _pen
  ..color = color
  ..strokeWidth = width;

extension on Canvas {
  void sky(Color color) => drawRect(_field, _fill..color = color);

  void line(String data, [Color color = _ink, double width = 2]) =>
      drawPath(_plate(data), _stroke(color, width));

  void shape(String data, Color color, {Color edge = _ink, double width = 2}) {
    final path = _plate(data);
    drawPath(path, _fill..color = color);
    if (width > 0) drawPath(path, _stroke(edge, width));
  }

  void disk(
    double x,
    double y,
    double radius,
    Color color, [
    double width = 0,
  ]) {
    final center = Offset(x, y);
    drawCircle(center, radius, _fill..color = color);
    if (width > 0) drawCircle(center, radius, _stroke(_ink, width));
  }

  void shade(String mask, [Color color = _ink]) =>
      drawPath(_plate(mask), _screens[color]!);

  void sea() {
    shape('M-2 77H102V102H-2Z', _blue);
    line(
      'M-3 84Q6 88 15 84T33 84T51 84T69 84T87 84T105 84'
      'M22 94Q31 90 40 94T58 94T76 94T94 94',
      _paper,
      2.6,
    );
    line('M39 88H55M73 80H87M24 99H36M88 89H100', _ink, 1.6);
  }

  void lighthouse(Stamp s) {
    sky(_blue);
    disk(83, 16, 11, _orange, 2);
    line('M7 16Q12 14 15 20Q16 14 23 14M21 25Q25 23 28 27Q30 22 34 22', _paper);
    shape(
      s.large ? 'M48 30L101 28V55L48 35Z' : 'M48 30L-1 28V55L48 35Z',
      _paper,
      width: 0,
    );
    shade(s.large ? 'M48 34L100 44V55Z' : 'M48 34L0 44V55Z', _orange);
    sea();
    shape('M41 25V17L49 10L57 17V25Z', _orange);
    line('M49 10V6M40 23H58');
    shape('M39 23H59V38H39Z', _paper);
    disk(49, 31, 5, _orange, 1.7);
    shape('M38 40H60L68 83H30Z', _paper);
    if (s.small) {
      shape('M37 47H61L63 55H35ZM34 64H64L66 72H32Z', _orange, width: 1.6);
    } else {
      shape('M36 53H62L65 67H33Z', _orange, width: 1.6);
    }
    shade('M53 41H60L68 83H55Z');
    shape('M33 37H65L61 42H37Z', _ink);
    line('M33 38V32M65 38V32');
    shape('M8 90L19 79L26 80L33 73L45 80L58 76L74 79L86 90Z', _ink);
    line('M21 85L33 78L38 81M64 82L73 84', _paper);
  }

  void yacht(Stamp s) {
    sky(_paper);
    disk(27, 35, 22, _orange);
    line('M27 8V2M9 15L5 10M5 25L0 23M43 14L47 9', _orange, 2.5);
    line('M72 21Q76 18 81 24Q83 17 90 17M81 33Q85 31 88 35Q90 31 94 31');
    sea();
    line('M55 8V74', _ink, 3);
    shape('M55 8L74 12L55 18Z', _orange);
    shape('M61 29Q74 45 90 64L61 66Z', _orange);
    line('M66 46L77 60H66', _paper);
    if (s.large) {
      shape('M49 18L21 23Q10 41 13 65L49 62Z', _blue);
      line('M22 31L44 27M18 54L42 51', _paper, 3);
    } else {
      shape('M49 17L9 66L49 62Z', _blue);
      line('M26 54L42 35V53Z', _paper);
    }
    shape('M9 70L93 68L81 85H28Z', _ink);
    line('M8 68L94 66', _ink, 3);
    if (s.small) {
      for (var i = 0; i < 4; i++) {
        disk(32 + 14.0 * i, 77, 3.4, _paper);
      }
    } else {
      disk(39, 77, 3.4, _paper);
      disk(67, 77, 3.4, _paper);
    }
  }

  void balloon(Stamp s) {
    sky(_blue);
    shape(
      'M-1 23Q4 14 9 19Q15 6 24 22L20 26H-1ZM67 70Q73 59 81 65'
      'Q91 47 102 63V73H67Z',
      _paper,
      width: 0,
    );
    line('M3 32H15M83 78H99M5 59H18', _paper, 1.6);
    shape(
      s.small
          ? 'M93 8A11 11 0 1 0 94 27Q80 21 93 8Z'
          : 'M85 5L88 14L98 17L88 20L85 30L82 20L72 17L82 14Z',
      _paper,
      width: 0,
    );
    shape('M36 73Q12 52 15 33C18 -2 73 -4 77 33Q80 52 56 73Z', _orange);
    shape('M41 72Q23 33 46 8Q69 33 51 72Z', _paper, width: 1.6);
    shade('M52 8Q94 26 56 72H46Q74 34 52 8Z');
    if (s.large) {
      shape(
        'M15 37L24 25L35 39L46 25L57 39L68 25L77 37L68 52L57 39'
        'L46 53L35 39L24 52Z',
        _blue,
        width: 1.8,
      );
    } else {
      shape('M15 31Q46 35 77 31L76 46Q46 50 16 46Z', _blue);
    }
    shape('M34 68H58L55 74H37Z', _ink);
    line('M37 74L41 84M55 74L51 84M46 74V84', _paper);
    shape('M36 82H56L53 94H39Z', _orange);
    line('M38 86H54M43 88V93M49 88V93', _ink, 1.5);
  }

  void mill(Stamp s) {
    sky(_orange);
    disk(72, 32, 28, _paper);
    shape('M-2 70Q30 58 65 74Q87 62 102 64V102H-2Z', _blue);
    line(
      'M0 72Q24 70 35 76M74 76L99 70M72 82L101 79M30 98L40 92M77 98L67 92',
      _paper,
    );
    shape('M38 36H62L74 91H26Z', _paper);
    shade('M57 44H64L74 91H60Z');
    shape('M30 39L50 20L70 39Z', _blue);
    if (s.small) {
      shape('M41 91V70H59V91Z', _ink);
      line('M44 74L56 87M44 87L56 74', _paper);
    } else {
      shape('M41 91V79A9 9 0 1 1 59 79V91Z', _ink);
      disk(54, 83, 1.6, _paper);
    }
    save();
    translate(50, 35);
    if (s.large) rotate(math.pi / 4);
    for (var i = 0; i < 4; i++) {
      shape('M0 0V-30H-10L-6 -9H0Z', _paper, width: 2.6);
      line('M-7 -24H0M-6 -18H0', _ink, 1.6);
      rotate(math.pi / 2);
    }
    disk(0, 0, 5.5, _orange, 2.6);
    restore();
  }

  void rocket(Stamp s) {
    sky(_ink);
    disk(23, 23, 13, _orange);
    shade('M22 10Q32 23 17 34Q30 40 36 26Q37 14 22 10Z', _paper);
    if (s.small) {
      save();
      translate(23, 23);
      rotate(-.42);
      drawOval(const Rect.fromLTRB(-22, -5, 22, 5), _stroke(_paper, 3));
      restore();
    }
    line('M10 49H19M14.5 44V54M83 69H95M89 63V75M51 12H57M54 9V15', _paper);
    line('M98 37L76 59M68 79L50 97M19 62L4 77', _blue, 3);
    save();
    translate(55, 48);
    rotate(math.pi / 4);
    shape('M-10 33L-4 58L0 49L4 58L10 33Z', _orange, width: 0);
    line('M0 34V43', _paper, 3);
    shape('M-11 0Q-31 13 -25 36L-9 24H9L25 36Q31 13 11 0Z', _orange);
    shape('M-11 30Q-24 -23 0 -49Q24 -23 11 30Z', _paper);
    shape('M-12 -26Q-8 -41 0 -49Q8 -41 12 -26Z', _orange);
    shade('M6 -25Q20 -1 11 29H4Q11 3 6 -25Z', _blue);
    if (s.large) {
      disk(0, -13, 7.3, _blue, 2.6);
      disk(0, 7, 7.3, _blue, 2.6);
    } else {
      disk(0, -3, 10, _blue, 2.6);
    }
    shape('M-13 21H13L11 30H-11Z', _blue);
    line('M-7 32H7', _paper, 2.8);
    restore();
  }

  void train(Stamp s) {
    sky(_blue);
    shape(
      'M28 34Q18 19 36 19Q34 7 47 12Q58 -2 72 9Q85 0 101 14V27'
      'Q86 26 82 21Q71 28 65 22Q57 30 49 24Q42 35 28 34Z',
      _paper,
    );
    shade(
      'M37 20Q62 12 77 17L94 25L83 21Q71 28 65 22Q57 30 49 24Q42 35 28 34Z',
    );
    shape('M24 51L19 34H39L34 51ZM44 51V43Q50 36 56 43V51Z', _ink);
    shape('M15 50H70V72H15Z', _orange);
    line('M11 49V72M25 51V71M54 51V71', _ink, 3);
    line('M30 55H49', _paper, 2.4);
    shape('M61 34H91V72H61Z', _orange);
    shape('M57 32H94V37H57Z', _ink);
    shape('M66 42H86V61H66Z', _paper);
    if (s.small) line('M76 42V61', _ink, 4);
    shape('M12 68H95V76H14L5 85H1Z', _ink);
    shape('M0 87H100V100H0Z', _paper);
    line('M0 91H100M25 97H38M44 97H58M64 97H78M84 97H99', _ink, 3);
    final wheels = s.large ? 5 : 3;
    final radius = s.large ? 7.7 : 10.5;
    for (var i = 0; i < wheels; i++) {
      final x = 25.0 + 60 * i / (wheels - 1);
      disk(x, 87 - radius, radius, _paper, 2.8);
      disk(x, 87 - radius, radius * .53, _ink);
    }
  }

  void whale(Stamp s) {
    sky(_orange);
    disk(76, 24, 16, _paper);
    line('M65 22Q71 20 73 25Q75 20 82 21M83 13Q86 11 88 15Q91 11 94 12');
    sea();
    line('M37 42Q37 11 13 21M37 42Q37 7 57 16', _ink, 7);
    line('M37 42Q37 11 13 21M37 42Q37 7 57 16', _paper, 4);
    if (s.large) {
      line('M34 40Q30 24 8 33M40 40Q44 21 62 28', _ink, 7);
      line('M34 40Q30 24 8 33M40 40Q44 21 62 28', _paper, 4);
    }
    shape(
      'M6 61C6 31 46 30 61 48Q91 78 82 51Q68 52 66 38Q82 36 86 46'
      'Q89 37 98 36Q100 49 91 52C99 93 9 96 6 61Z',
      _blue,
      width: 2.6,
    );
    shade('M13 63Q44 78 83 64Q78 81 47 82Q16 84 13 63Z');
    shape('M8 64Q29 68 42 57Q42 77 64 79Q18 91 8 64Z', _paper);
    line('M16 66Q20 76 32 80M24 66Q30 78 42 80M33 64Q41 76 52 79', _ink, 1.6);
    if (s.small) {
      shape('M8 63Q27 68 42 57Q27 77 13 73Z', _ink);
    } else {
      line('M8 64Q29 68 42 57', _ink, 2.8);
    }
    disk(29, 51, 4.7, _paper);
    disk(28, 51, 2.7, _ink);
    shape('M48 57Q62 58 66 71Q51 72 48 57Z', _blue);
    line('M14 48Q17 44 24 43', _paper);
  }

  void saturn(Stamp s) {
    sky(_paper);
    line('M8 12H20M14 6V18M80 82H96M88 74V90M32 88H40M36 84V92');
    disk(67, 9, 2, _ink);
    disk(56, 90, 2, _ink);
    disk(8, 52, 1.6, _ink);
    disk(89, 49, 1.6, _ink);
    disk(50, 13, 7.5, _blue, 2);
    if (s.small) disk(30, 13, 7.5, _blue, 2);
    save();
    translate(51, 52);
    rotate(s.large ? -.4 : .4);
    const orbit = Rect.fromLTRB(-50, -11, 50, 11);
    drawOval(orbit, _stroke(_ink, 9));
    drawOval(orbit, _stroke(_blue, 5));
    disk(0, 0, 26, _orange, 2.6);
    line('M-18 -14Q0 -7 18 -14M-23 -4Q0 3 23 -4', _paper, 3.5);
    shade('M14 -21Q28 4 0 25A25 25 0 0 0 14 -21Z');
    drawArc(orbit, 0, math.pi, false, _stroke(_ink, 9));
    drawArc(orbit, 0, math.pi, false, _stroke(_blue, 5));
    restore();
  }

  void mountains(Stamp s) {
    sky(_paper);
    if (s.small) {
      shape('M37 7A18 18 0 1 0 43 35Q19 35 37 7Z', _orange, width: 0);
    } else {
      disk(27, 24, 18, _orange);
    }
    shape('M-2 61L15 41L36 58L67 8L103 62V102H-2Z', _blue);
    shape('M47 40L67 8L88 40L71 32L67 40L62 30Z', _paper);
    shade('M67 40L71 32L87 41L100 61V75L66 68Z');
    line('M11 52L16 47L20 51M55 42L45 59M59 46L53 57', _paper, 1.7);
    line('M-2 32L102 57', _ink, 3);
    save();
    translate(34, 41);
    cabin();
    if (s.large) {
      translate(39, 9);
      cabin();
    }
    restore();
    shape(
      'M4 96L14 76L23 92L30 85L39 98L47 89L56 96L67 89L75 96L90 78L104 96V101H4Z',
      _ink,
    );
  }

  void satellite(Stamp s) {
    sky(_ink);
    disk(19, 20, 12, _orange);
    shade('M18 8Q28 24 11 29Q27 38 31 21Q30 9 18 8Z');
    line('M5 38H13M9 34V42M75 10H85M80 5V15', _paper);
    shape('M-3 100Q38 58 102 81V103H-3Z', _blue, edge: _paper);
    shape(
      'M28 103L32 89L56 81L62 89L78 91L73 103Z M80 79L90 91L103 88V80Z',
      _paper,
      width: 0,
    );
    shade('M18 101Q70 73 105 85V103H18Z');
    save();
    translate(51, 49);
    rotate(-.42);
    line('M-25 0H25M0 -25V-9M0 13V22', _paper, 4);
    for (final sign in [-1.0, 1.0]) {
      save();
      scale(sign, 1);
      translate(17, 0);
      for (var i = 0; i < (s.large ? 3 : 2); i++) {
        shape('M0 -14H10V14H0Z', _blue, edge: _paper, width: 1.6);
        line('M0 -5H10M0 5H10', _paper, 1.4);
        translate(10, 0);
      }
      restore();
    }
    shape('M-13 -12H13V12L8 16H-8L-13 12Z', _orange);
    shape('M-13 -12H13V-5H-13ZM-13 8H13L8 14H-8Z', _paper);
    if (s.small) {
      disk(-5, 1, 3.6, _ink);
      disk(5, 1, 3.6, _ink);
    } else {
      disk(0, 1, 3.6, _ink);
    }
    shape('M-16 -31Q-13 -6 16 -31Z', _paper);
    line('M0 -28V-38', _paper, 2.5);
    disk(0, -39, 3.5, _orange);
    restore();
  }

  void volcano(Stamp s) {
    sky(_blue);
    disk(79, 24, 16, _paper);
    line('M-1 26H14M8 31H27M72 48H98M82 42H103', _paper);
    if (s.large) {
      shape('M40 43L20 14L39 26L39 3L49 25L67 10L55 43Z', _orange);
      shape('M43 40L38 32L47 36L53 29L51 40Z', _paper, width: 0);
      disk(27, 8, 3, _orange, 1.5);
      disk(58, 25, 3.2, _orange, 1.5);
    } else {
      shape(
        'M41 43Q47 31 34 31C24 33 21 24 24 20C8 24 5 5 24 8Q33 -1 42 9C54 4 63 13 59 22Q66 32 54 34L53 43Z',
        _paper,
      );
      shade(
        'M10 15Q30 19 40 14Q46 25 59 22Q66 32 54 34L53 43H41Q47 31 34 31Q21 32 24 20Q16 22 10 15Z',
      );
    }
    shape('M-3 84L15 69L38 39H57L76 65L103 82V102H-3Z', _ink);
    shape(
      'M-2 86L21 67L36 48L19 79L38 64L28 87L53 74L72 91H-2Z',
      _paper,
      width: 0,
    );
    shade('M3 83L32 60L23 80L40 71L32 88H3Z');
    shape('M35 42Q46 38 59 42L66 52L53 48L46 53L40 48L29 53Z', _orange);
    line('M46 48L40 60L47 63L41 78', _orange, 5);
    if (s.small) line('M56 46L60 57L57 62L69 76', _orange, 5);
    shape('M-1 89L18 84L27 90L73 83L102 87V101H-1Z', _blue);
    line('M25 94H46M54 91H74M77 96H94', _paper, 2.5);
  }

  void tent(Stamp s) {
    sky(_blue);
    disk(74, 24, 17, _paper);
    line('M11 13H21M16 8V18', _paper, 2.6);
    if (s.small) line('M26 27H36M31 22V32M34 10H42M38 6V14', _paper, 2.6);
    shape('M-2 59L20 40L37 53L63 20L102 62V94H-2Z', _paper);
    shade('M50 39L63 20L97 59L73 52L63 39L56 46Z');
    for (final x in [9.0, 89.0]) {
      save();
      translate(x, 45);
      shape('M0 -16L-9 4H-5L-13 20H-2V35H2V20H13L5 4H9Z', _ink);
      restore();
    }
    shape('M-1 72Q23 64 58 73Q83 77 103 68V102H-1Z', _blue);
    line('M22 94L49 91M61 94L83 91M89 89L98 88', _paper);
    shape('M11 81L34 38L70 43L91 79L58 87Z', _orange, width: 2.6);
    shade('M35 40L70 43L91 79L58 87Z');
    line('M34 38L58 87M33 36L2 74M69 41L98 72');
    line('M70 46L77 62', _paper, 2.4);
    if (s.large) {
      shape('M21 81L34 50L49 85Z', _ink);
      line('M47 80L35 53L38 80Z', _paper, 2.5);
    } else {
      line('M34 50V83', _ink, 3);
      line('M37 54V64', _paper, 2);
    }
  }

  void castle(Stamp s) {
    sky(_orange);
    disk(50, 42, 34, _paper);
    line('M4 23H22M37 11H56M57 16H73M81 8H95', _paper, 1.7);
    shape('M36 58V31H50V45H65V65Z', _blue);
    line('M43 32V15', _ink, 2.6);
    shape('M43 15L61 20L43 25Z', _blue);
    for (final x in [20.0, 80.0]) {
      save();
      translate(x, 43);
      shape('M-10 -3H10V42H-10Z', _paper);
      shade('M3 1H10V42H3Z');
      if (s.large) {
        shape('M-15 0L0 -30L15 0Z', _blue);
        line('M-8 -4L0 -21', _paper);
      } else {
        shape('M-14 0V-17H-8V-10H-3V-17H3V-10H8V-17H14V0Z', _blue);
      }
      line('M-13 0H13M0 8V16', _ink, 3);
      restore();
    }
    shape('M25 87V50H32V55H39V50H46V55H54V50H61V55H68V50H75V87Z', _paper);
    shape('M40 87V77A10 10 0 0 1 60 77V87Z', _ink);
    line('M44 76H56M49 73V86M54 75V86', _orange, 1.6);
    if (s.small) {
      line('M43 59V63M57 59V63', _ink, 4.5);
    } else {
      line('M50 59V63', _ink, 4.5);
    }
    shape('M-1 91L23 83L37 87L57 84L79 87L102 79V102H-1Z', _blue);
    line('M25 94H54M71 93H88', _paper);
  }

  void camera(Stamp s) {
    sky(_paper);
    disk(51, 46, 42, _orange);
    shade('M11 45Q60 76 90 32Q97 86 55 88Q15 89 11 45Z');
    line('M6 17L13 24M4 29L10 30M94 15L87 22M96 27L90 29');
    save();
    translate(50, 53);
    rotate(-.15);
    save();
    translate(s.small ? 29 : -29, -26);
    shape('M-6 2V-6H6V2Z', _paper);
    restore();
    shape('M-41 -23H-18L-12 -33H12L18 -23H41V28H-41Z', _ink, width: 3);
    shape('M-41 -23H-18L-12 -33H12L18 -23H41V-9H-41Z', _paper);
    shape('M-38 -8H38V24H-38Z', _blue, width: 0);
    line('M-35 -1V18M-30 -1V18M30 -1V18M35 -1V18', _paper, 1.5);
    shape('M-9 -28H9V-22H-9Z', _blue);
    disk(0, 4, 25, _paper, 3);
    disk(0, 4, 20, _ink);
    if (s.large) {
      disk(0, 4, 17, _orange);
      line('M-13 0H-6M6 0H13M-13 7H-6M6 7H13', _ink, 2.8);
    } else {
      disk(0, 4, 15, _blue, 2);
      disk(0, 4, 8, _ink, 1);
      disk(-6, -2, 5, _paper);
      disk(6, 8, 2.2, _paper);
    }
    restore();
    line('M34 93L65 88M58 95L85 91');
  }

  void owl(Stamp s) {
    sky(_ink);
    disk(51, 44, 37, _orange);
    shade('M13 44Q67 70 87 28Q93 78 55 83Q17 85 13 44Z');
    line('M8 16H17M12 12V20M82 9H94M88 3V15M87 73H95M91 69V77', _paper);
    line('M-3 95L103 79M72 84L89 92', _paper, 4);
    shape('M27 50Q26 83 52 86Q75 84 73 47Z', _paper, width: 2.5);
    line('M41 84V90M46 83V89M55 84V90M60 83V89', _orange, 3);
    for (var i = 0; i < 2; i++) {
      save();
      if (i == 1) {
        translate(100, 0);
        scale(-1, 1);
      }
      if (s.large) {
        shape(
          'M34 43L1 27Q0 58 9 57L11 51Q12 69 20 64L21 56Q24 68 33 57Z',
          _blue,
        );
        line('M7 38L25 46M9 45L21 50', _paper, 2);
      } else {
        shape('M34 43Q15 52 30 77L38 59Z', _blue);
        line('M29 54L30 65', _paper, 2);
      }
      restore();
    }
    shape(
      'M24 17L39 25Q50 21 61 25L76 17L73 38Q81 64 50 65Q19 64 27 38Z',
      _blue,
      width: 2.5,
    );
    for (final x in [38.0, 62.0]) {
      disk(x, 43, 13, _paper, 2);
      if (s.small && x > 50) {
        line('M55 43Q62 49 69 43', _ink, 3.4);
      } else {
        disk(x, 43, 7, _ink);
        disk(x + 2, 40, 2.5, _paper);
      }
    }
    shape('M45 54L50 62L55 54Z', _orange);
    line('M40 68L44 72L48 68M52 68L56 72L60 68M46 75L50 79L54 75');
  }

  void cabin() {
    line('M0 0V10M-5 -1L5 1', _ink, 4);
    shape('M-10 9H10L14 15V29L10 34H-10L-14 29V15Z', _orange, width: 2.6);
    shape('M-10 15H10V25H-10Z', _paper);
    line('M0 15V25');
  }
}
