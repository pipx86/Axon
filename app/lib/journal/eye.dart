import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../design/sound.dart';
import 'cover_art.dart';

// A loose insert, deliberately outside TrainingRun and the daily journal.
void openEye(BuildContext context) {
  JournalSound.press.play();
  showDialog<void>(context: context, builder: (_) => const _Extra());
}

class _Extra extends StatefulWidget {
  const _Extra();

  @override
  State<_Extra> createState() => _ExtraState();
}

class _ExtraState extends State<_Extra> {
  final _random = math.Random();
  late int _odd = _random.nextInt(16);
  int? _pick;

  void _again() {
    setState(() {
      _odd = (_odd + 1 + _random.nextInt(15)) % 16;
      _pick = null;
    });
  }

  void _look(int i) {
    JournalSound.press.play();
    setState(() => _pick = i);
  }

  @override
  Widget build(BuildContext context) {
    final found = _pick == _odd;
    final inks = context.inks;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      constraints: const BoxConstraints(maxWidth: 350),
      shape: const RoundedRectangleBorder(),
      backgroundColor: inks.paper,
      child: SingleChildScrollView(
        child: DefaultTextStyle(
          style: const TextStyle(
            fontFamily: 'Onest',
            color: InkColors.cream,
            fontSize: 16,
            height: 1.25,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Material(
                color: inks.cover,
                textStyle: const TextStyle(color: InkColors.cream),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 17, right: 4),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Caption('Секретный выпуск  /  № 00'),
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
                      color: InkColors.cream,
                      indent: 17,
                      endIndent: 17,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(17, 15, 17, 8),
                      child: Headline(
                        found ? 'Есть контакт!' : 'Кто не как все?',
                        34,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: AspectRatio(
                        aspectRatio: 1.15,
                        child: found
                            ? _wink()
                            : Column(
                                children: [
                                  for (var row = 0; row < 4; row++)
                                    Expanded(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          for (var col = 0; col < 4; col++)
                                            _eye(row * 4 + col),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Perforation(),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(17),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    found
                        ? 'Ты меня заметил. А я тебя — ещё на обложке.'
                        : _pick == null
                        ? 'Найди глаз, который смотрит в другую сторону.'
                        : 'Этот смотрит вправо. А кто налево?',
                    style: TextStyle(
                      color: inks.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (found)
                Padding(
                  padding: const EdgeInsets.fromLTRB(17, 0, 17, 17),
                  child: IssueAction('Ещё раз', _again),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _eye(int i) => Expanded(
    child: Semantics(
      label: 'Глаз ${i + 1}, смотрит ${i == _odd ? 'влево' : 'вправо'}',
      button: true,
      child: InkWell(
        onTap: () => _look(i),
        child: CustomPaint(
          painter: _Gaze(i == _odd ? -1 : 1, i == _pick ? 1 : 0),
        ),
      ),
    ),
  );

  Widget _wink() => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 660),
    builder: (_, t, _) => CustomPaint(
      painter: _Gaze(0, math.pow(math.sin(t * math.pi), 6).toDouble()),
    ),
  );
}

class _Gaze extends CustomPainter {
  const _Gaze(this.side, this.wink);
  final int side;
  final double wink;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide * .35;
    final pen = Paint()..color = InkColors.orange;
    canvas.translate(size.width / 2, size.height / 2);
    if (side == 0) {
      canvas.drawCircle(Offset.zero, radius * 1.12, pen);
      canvas.save();
      for (int i = 0; i < 16; i++) {
        pen.strokeWidth = radius * .026;
        canvas.drawLine(
          Offset(0, radius * 1.2),
          Offset(0, radius * (i.isEven ? 1.39 : 1.29)),
          pen,
        );
        canvas.rotate(math.pi / 8);
      }
      canvas.restore();
    }
    canvas.scale(1, 1 - .90 * wink);
    canvas.drawCircle(Offset.zero, radius, pen..color = InkColors.cream);
    if (wink > .68) return;
    canvas.translate(side * radius * .36, -radius * .15);
    canvas.drawCircle(Offset.zero, radius * .45, pen..color = InkColors.blue);
    canvas.drawCircle(
      Offset(radius * .14, -radius * .14),
      radius * .135,
      pen..color = InkColors.cream,
    );
  }

  @override
  bool shouldRepaint(_Gaze oldDelegate) =>
      side != oldDelegate.side || wink != oldDelegate.wink;
}
