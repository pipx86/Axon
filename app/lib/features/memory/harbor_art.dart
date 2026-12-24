part of 'artwork.dart';

class HarborPainter extends ScenePainter {
  const HarborPainter(this.scene, {this.detail});

  final HarborScene scene;
  final HarborDetail? detail;

  @override
  Rect get _view => switch (detail) {
    null => const Rect.fromLTWH(0, 0, 360, 316),
    HarborDetail.ship => const Rect.fromLTWH(204, 164, 125, 53),
    HarborDetail.pier => const Rect.fromLTWH(1, 231, 74, 77),
    HarborDetail.bands => const Rect.fromLTWH(4, 6, 94, 166),
    HarborDetail.flag => const Rect.fromLTWH(233, 3, 113, 67),
    HarborDetail.symbol ||
    HarborDetail.cargo => const Rect.fromLTWH(245, 220, 111, 92),
    HarborDetail.windows => const Rect.fromLTWH(78, 162, 134, 54),
    HarborDetail.ring => const Rect.fromLTWH(70, 224, 179, 90),
  };

  @override
  void _draw(Canvas canvas) {
    final p = _Harbor(canvas, scene);
    switch (detail) {
      case null:
        p
          ..coast()
          ..tower()
          ..sea()
          ..flag()
          ..tug()
          ..dock()
          ..sign()
          ..posts()
          ..crate();
      case HarborDetail.bands:
        p.tower();
      case HarborDetail.flag:
        p.flag();
      case HarborDetail.ship || HarborDetail.windows:
        p.tug();
      case HarborDetail.pier:
        p.sign();
      case HarborDetail.ring:
        p.posts();
      case HarborDetail.symbol || HarborDetail.cargo:
        p.crate();
    }
  }

  @override
  bool shouldRepaint(HarborPainter oldDelegate) =>
      oldDelegate.scene != scene || oldDelegate.detail != detail;
}

class _Harbor extends _Press {
  _Harbor(super.canvas, this.scene);
  final HarborScene scene;

  void coast() {
    disc(137, 83, 73, _orange);
    screen('M66 70Q142 130 210 77A73 73 0 0 1 66 99Z');
    path('M82 34H100Q105 25 115 30Q125 11 141 31H167L160 37H82Z', _paper, 1.5);
    path('M294 82H307Q314 68 327 73Q343 54 358 79H368V88H288Z', _paper, 1.6);
    path(
      'M180 54Q190 49 197 57Q205 46 218 49Q205 53 198 65Z M205 30Q212 26 218 31Q225 23 232 26L218 38Z',
      _ink,
      1.2,
    );
    path(
      'M-2 137L19 123L56 132L81 112L104 133L135 113L174 143L234 125L271 134L304 111L327 129L363 102V166H-2Z',
      _blue,
    );
    path(
      'M295 122L305 111L317 122L306 118L303 123Z M325 134L363 106V113Z',
      _paper,
      0,
    );
    screen('M-3 132L44 139L83 116L120 145L367 140V161H-3Z');
  }

  void tower() {
    path('M50 14V35', null, 2.8);
    disc(50, 14, 3.2, _ink);
    path('M26 40L50 22L74 40Z', _orange, 2.6);
    box(34, 41, 32, 21, _ink);
    box(38, 43, 24, 16, _orange);
    disc(50, 51, 6, _paper);
    path('M41 43V60M59 43V60M24 50V63H76V50M24 51H34M66 51H76', null, 2);
    box(23, 61, 54, 7, _ink, 2);
    path('M34 68H66L77 162H23Z', _paper, 2.8);
    for (var i = 0; i < scene.bands; i++) {
      final y = 75.0 + i * 20;
      final dx = (y - 68) * 11 / 94;
      canvas.drawPath(
        Path()
          ..moveTo(35 - dx, y)
          ..lineTo(65 + dx, y)
          ..lineTo(66.3 + dx, y + 12)
          ..lineTo(33.7 - dx, y + 12)
          ..close(),
        _fill..color = _blue,
      );
    }
    screen('M56 70H65L76 160H53Z');
    path('M-2 165L25 154L51 156L72 151L96 165Z', _ink, 1.8);
  }

  void sea() {
    box(0, 165, 360, 80, _blue);
    path('M0 164H360', null, 2.5);
    path(
      'M0 177H54M18 185H65M30 198H88M336 193H364M308 211H348M14 217H65M105 220H223M245 216H285M0 226H36',
      null,
      2,
      _paper,
    );
    path(
      'M9 208L15 203L20 208L26 203L31 208M333 180L339 175L345 180L351 175L357 180',
      null,
      2,
      _paper,
    );
    path('M54 208Q184 194 325 209L292 215L116 217Z', _ink, 0);
  }

  void flag() {
    path('M247 14V148', null, 4);
    disc(247, 13, 4, _orange, 2);
    path(
      scene.forked
          ? 'M248 18H324L304 38L324 58H248Z'
          : 'M248 18L327 38L248 58Z',
      scene.flagBlue ? _blue : _orange,
      2.7,
    );
    path('M254 23V52', null, 2, _paper);
  }

  void tug() {
    path('M249 68L326 151M245 74L201 128', null, 1.7);
    path(
      'M103 89Q73 96 77 77Q91 81 93 71Q104 55 115 72Q133 68 134 86L126 95Z',
      _ink,
    );
    path('M110 89H136L145 145H115Z', _ink, 2.5);
    path('M114 100H136L139 118H116Z', _orange, 0);
    path(
      'M74 164V142H159M75 152H156M90 164V143M107 164V143M124 164V143',
      null,
      2,
    );
    path('M155 146L161 102H227L239 144Z', _paper, 2.8);
    box(152, 98, 84, 8, _ink, 3);
    box(172, 91, 24, 7, _orange, 2, 2);
    path(
      'M167 112H184V131H164Z M191 112H205V131H191Z M212 112H224L230 131H212Z',
      _blue,
      2.1,
    );
    path('M169 125L177 116M193 124L200 116M216 124L223 116', null, 2, _paper);
    box(139, 138, 119, 29, _paper, 4, 2.7);
    path('M147 146H215M147 151H215M147 156H215', null, 2.1);
    path(
      'M265 158V135L319 129V151M266 146L318 139M283 155V134M302 151V132',
      null,
      2.1,
    );
    box(308, 143, 17, 7, _ink, 2);
    path(
      'M57 161Q238 169 348 144L315 200Q304 211 272 211H104Q81 210 72 192Z',
      _orange,
      3,
    );
    path('M60 165Q238 173 344 149', null, 4.8);
    path('M83 200H313L301 210H101Z', _ink, 1.5);
    screen('M110 196H301L333 165L315 197L303 200H105Z');
    for (var i = 0; i < scene.windows; i++) {
      final x = 97.0 + 19 * i;
      disc(x, 184, 7, _ink);
      disc(x, 184, 4.2, _paper);
    }
    box(212, 169, 100, 28, _paper, 3, 2);
    type(scene.ship.toUpperCase(), 262, 182, 20, _ink);
  }

  void dock() {
    box(0, 235, 360, 83, _paper);
    box(0, 232, 360, 5, _ink);
    path(
      'M0 247H360M0 271H360M0 302H360M84 237L23 317M202 237L216 316M278 237L341 318',
      null,
      1.5,
    );
    screen('M0 238H360V244H0Z M260 300H336L363 315H279Z');
  }

  void sign() {
    box(32, 288, 10, 30, _ink);
    box(11, 243, 57, 55, _ink, 4);
    box(7, 239, 57, 55, _blue, 4, 2.4);
    box(11, 243, 49, 47, _paper, 2);
    box(13, 245, 45, 43, _blue, 2);
    type('${scene.pier}', 35, 265, 33, _paper);
  }

  void posts() {
    for (var i = 0; i < 4; i++) {
      final x = 96.0 + i * 42;
      box(x - 11, 237, 22, 63, _ink, 4);
      box(x - 6, 242, 3, 52, _paper, 1);
      box(x - 14, 233, 28, 10, _paper, 3, 2.5);
      if (scene.ring != i) continue;
      canvas.save();
      canvas.translate(x, 270);
      disc(0, 0, 22, _paper, 2.6);
      for (var j = 0; j < 4; j++) {
        path('M-6 -21H6L4 -11H-4Z', _orange, 1);
        canvas.rotate(math.pi / 2);
      }
      disc(0, 0, 11, _ink, 1.5);
      box(-6, -8, 3, 16, _paper);
      canvas.restore();
    }
  }

  void crate() {
    final color = scene.crateBlue ? _blue : _orange;
    path('M249 240L264 226H348V291L335 305H249Z', color, 2.8);
    path('M249 240H335L348 226M335 240V305', null, 2.2);
    screen('M336 241L348 227V290L336 303Z');
    path('M255 248L329 298M255 298L329 248', null, 3.5);
    path('M256 234H335M256 245H329M255 300H329', null, 1.7, _paper);
    canvas.save();
    canvas.translate(292, 273);
    emblem(scene.symbol);
    canvas.restore();
  }
}
