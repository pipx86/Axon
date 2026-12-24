import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../design/journal.dart';
import '../../design/palette.dart';
import '../../design/sound.dart';
import '../../training/exercise.dart';
import '../../training/pilot.dart';
import 'album.dart';
import 'focus.dart';

class TimedFocus extends StatefulWidget {
  const TimedFocus({super.key, required ExerciseSession this.session});
  const TimedFocus.preview({super.key}) : session = null;

  final ExerciseSession? session;

  @override
  State<TimedFocus> createState() => _TimedFocusState();
}

class _TimedFocusState extends State<TimedFocus> {
  late FocusPace _pace = FocusPace.values[(widget.session?.level ?? 1) - 1];
  late List<AlbumRound>? _album = widget.session?.itemsFor(
    generateTimedAlbum(widget.session!.seed),
  );
  bool _finished = false;
  int _index = 0;
  int _score = 0;
  int _missedMask = 0;
  int? _choice;

  void _preview(FocusPace pace) {
    if (_album != null && _choice == null) return;
    setState(() {
      _pace = pace;
      _album = generateTimedAlbum(Random().nextInt(1 << 31));
      _index = _score = 0;
      _choice = null;
    });
  }

  void _answer(int index) {
    if (_choice != null || _album == null) return;
    JournalSound.answer();
    if (widget.session case final session? when session.reviewMask == null) {
      final round = _album![_index];
      final original = round.original[round.target];
      Pilot.stamp(
        session,
        original.motif.index,
        original.large != round.replacement.large,
        round.target != index,
      );
    }
    setState(() {
      _choice = index;
      if (index == _album![_index].target) {
        _score++;
      } else if (widget.session?.daily == true) {
        _missedMask |= 1 << _index;
      }
    });
  }

  void _next() {
    final album = _album;
    if (_finished || _choice == null || album == null) return;
    if (_index < album.length - 1) {
      setState(() {
        _choice = null;
        _index++;
      });
      return;
    }
    final session = widget.session;
    if (session == null) {
      _preview(_pace);
      return;
    }
    _finished = true;
    session.onComplete(
      ExerciseScore(
        correct: _score,
        total: album.length,
        missedMask: _missedMask,
        insight: _score == album.length
            ? 'Все подмены найдены с первого раза.'
            : 'Запоминай марки по рядам: сначала силуэт, потом число и форму деталей.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final album = _album;
    if (album == null) return FocusStart(initial: _pace, onStart: _preview);
    final session = widget.session;
    final round = album[_index];
    final last = _index == album.length - 1;
    return FocusPage(
      heading: '0${_index + 1} / 0${album.length}',
      onExit: session?.onExit ?? () => setState(() => _album = null),
      exitLabel: session == null ? 'На обложку' : 'Выйти из задания',
      action: _choice == null
          ? null
          : IssueAction(
              last
                  ? session?.finishLabel ?? 'Сыграть ещё раз'
                  : _index == 0
                  ? 'Второй раунд'
                  : 'Третий раунд',
              _next,
            ),
      child: _choice == null
          ? _TimedSheet(round: round, seconds: _pace.seconds, onAnswer: _answer)
          : _Comparison(
              round: round,
              choice: _choice!,
              score: last ? (correct: _score, total: album.length) : null,
            ),
    );
  }
}

class _Comparison extends StatefulWidget {
  const _Comparison({
    required this.round,
    required this.choice,
    required this.score,
  });

  final AlbumRound round;
  final int choice;
  final ({int correct, int total})? score;

  @override
  State<_Comparison> createState() => _ComparisonState();
}

class _ComparisonState extends State<_Comparison> {
  bool _copy = true;

  void _select(bool copy) {
    if (copy == _copy) return;
    Pilot.feature('compare');
    setState(() => _copy = copy);
  }

  Widget _version(bool copy, Stamp stamp) {
    final active = _copy == copy;
    final label = copy ? 'Стало' : 'Было';
    final detail = widget.round.difference(stamp);
    void select() => _select(copy);
    return Expanded(
      child: Semantics(
        label: '$label: $detail',
        checked: active,
        inMutuallyExclusiveGroup: true,
        excludeSemantics: true,
        onTap: select,
        child: InkWell(
          onTap: select,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                constraints: const BoxConstraints(minHeight: 48),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? context.inks.text : null,
                  border: Border.all(color: context.inks.text, width: 1.5),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    color: active ? context.inks.paper : context.inks.text,
                  ),
                  child: Caption(label),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                detail,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final round = widget.round;
    final before = round.original[round.target];
    final correct = widget.choice == round.target;
    final stamp = _copy ? round.replacement : before;
    return LayoutBuilder(
      builder: (context, bounds) {
        final short = bounds.maxHeight < 490;
        final side = min(
          bounds.maxWidth * .82,
          (bounds.maxHeight -
                  (correct ? 180 : 224) -
                  (widget.score == null ? 0 : 28))
              .clamp(162.0, 320.0),
        );
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Caption('Марка № ${round.target + 1} · ${before.motif.title}'),
              SizedBox(height: short ? 5 : 10),
              Headline(correct ? 'Верно!' : 'Подмена здесь', short ? 29 : 35),
              if (!correct) ...[
                const SizedBox(height: 8),
                Text(
                  'Твой выбор — «${round.original[widget.choice].motif.title}». На этой марке всё как в оригинале.',
                ),
              ],
              SizedBox(height: short ? 6 : 14),
              Center(
                child: SizedBox.square(
                  dimension: side,
                  child: Semantics(
                    hint: _copy ? 'Показать оригинал' : 'Показать подмену',
                    child: CustomPaint(
                      foregroundPainter: _DetailMarks(
                        stamp,
                        large: before.large != round.replacement.large,
                      ),
                      child: StampTile(
                        index: round.target,
                        stamp: stamp,
                        onPressed: () => _select(!_copy),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: short ? 6 : 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  _version(false, before),
                  _version(true, round.replacement),
                ],
              ),
              if (widget.score != null) ...[
                Divider(height: 20, thickness: 1.5, color: context.inks.text),
                Caption(
                  'С первого раза: ${widget.score!.correct} из ${widget.score!.total}',
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

// Registration marks in the 100 × 100 drawing area of StampArt, not the
// perforated edge. Frame the changed parts, never the number in the corner.
class _DetailMarks extends CustomPainter {
  const _DetailMarks(this.stamp, {required this.large});

  final Stamp stamp;
  final bool large;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 124);
    canvas.translate(11, 11);
    final path = Path();
    void frame(double left, double top, double right, double bottom) {
      final arm = min(7.0, min(right - left, bottom - top) * .32);
      for (final x in [left, right]) {
        for (final y in [top, bottom]) {
          path
            ..moveTo(x + (x == left ? arm : -arm), y)
            ..lineTo(x, y)
            ..lineTo(x, y + (y == top ? arm : -arm));
        }
      }
    }

    switch (stamp.motif) {
      case Motif.lighthouse:
        if (!large) {
          frame(30, 44, 68, 75);
        } else if (stamp.large) {
          frame(60, 25, 102, 58);
        } else {
          frame(-2, 25, 38, 58);
        }
      case Motif.yacht:
        large ? frame(6, 14, 52, 68) : frame(25, 70, 81, 84);
      case Motif.balloon:
        large ? frame(12, 21, 80, 57) : frame(69, 2, 101, 33);
      case Motif.mill:
        large ? frame(16, 1, 84, 69) : frame(38, 67, 62, 94);
      case Motif.rocket:
        large ? frame(38, 27, 77, 65) : frame(0, 8, 47, 38);
      case Motif.train:
        large ? frame(20, 62, 99, 91) : frame(62, 38, 90, 65);
      case Motif.whale:
        large ? frame(2, 9, 68, 45) : frame(4, 54, 46, 77);
      case Motif.saturn:
        large ? frame(-2, 24, 103, 80) : frame(18, 1, 62, 25);
      case Motif.mountains:
        large ? frame(55, 44, 91, 87) : frame(6, 3, 48, 45);
      case Motif.satellite:
        if (large) {
          frame(0, 49, 26, 82);
          frame(76, 16, 101, 49);
        } else {
          frame(39, 40, 64, 60);
        }
      case Motif.volcano:
        large ? frame(7, 0, 70, 45) : frame(51, 42, 75, 82);
      case Motif.tent:
        large ? frame(20, 46, 52, 88) : frame(7, 2, 46, 36);
      case Motif.castle:
        if (large) {
          frame(2, 10, 38, 47);
          frame(62, 10, 98, 47);
        } else {
          frame(37, 53, 63, 69);
        }
      case Motif.camera:
        if (large) {
          frame(29, 35, 72, 79);
        } else if (stamp.small) {
          frame(65, 12, 84, 31);
        } else {
          frame(8, 21, 27, 40);
        }
      case Motif.owl:
        if (large) {
          frame(0, 24, 39, 76);
          frame(61, 24, 100, 76);
        } else {
          frame(46, 27, 78, 59);
        }
    }
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 3.8
      ..color = InkColors.cream;
    canvas.drawPath(path, pen);
    canvas.drawPath(
      path,
      pen
        ..strokeWidth = 1.8
        ..color = InkColors.ink,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DetailMarks oldDelegate) =>
      stamp != oldDelegate.stamp || large != oldDelegate.large;
}

class _TimedSheet extends StatefulWidget {
  const _TimedSheet({
    required this.round,
    required this.seconds,
    required this.onAnswer,
  });

  final AlbumRound round;
  final int seconds;
  final ValueChanged<int> onAnswer;

  @override
  State<_TimedSheet> createState() => _TimedSheetState();
}

class _TimedSheetState extends State<_TimedSheet>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _clock = AnimationController(
    vsync: this,
    // Accessibility may shorten a fade, never the study interval.
    animationBehavior: AnimationBehavior.preserve,
  )..addListener(_tick);
  late final int _study = widget.seconds * 1000;
  late final int _fadeOut;
  late final int _duration;
  late final Animation<double> _opacity;
  bool _copy = false;
  bool _ready = false;
  bool _started = false;
  late final bool _reduced;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduced = MediaQuery.disableAnimationsOf(context);
    _fadeOut = _reduced ? 100 : 280;
    final fadeIn = _reduced ? 100 : 340;
    _duration = _study + 420 + fadeIn;
    _clock.duration = Duration(milliseconds: _duration);
    _opacity = _clock.drive(
      TweenSequence<double>([
        TweenSequenceItem(tween: ConstantTween(1.0), weight: _study.toDouble()),
        TweenSequenceItem(
          tween: Tween(
            begin: 1.0,
            end: 0.0,
          ).chain(CurveTween(curve: Curves.easeInOut)),
          weight: _fadeOut.toDouble(),
        ),
        TweenSequenceItem(tween: ConstantTween(0.0), weight: 420.0 - _fadeOut),
        TweenSequenceItem(
          tween: Tween(
            begin: 0.0,
            end: 1.0,
          ).chain(CurveTween(curve: Curves.easeInOut)),
          weight: fadeIn.toDouble(),
        ),
      ]),
    );
    WidgetsBinding.instance.addObserver(this);
    _clock.forward();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_ready && !_clock.isAnimating) _clock.forward();
    } else {
      _clock.stop();
    }
  }

  void _tick() {
    // Change the whole print behind a blank frame, never just the target.
    if (!_copy && _clock.value * _duration >= _study + _fadeOut) {
      setState(() => _copy = true);
    }
    if (_clock.isCompleted) setState(() => _ready = true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final round = widget.round;
    return FadeTransition(
      opacity: _opacity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Headline(_copy ? 'Найди подмену' : 'Запомни марки', 32),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 6,
            child: _copy
                ? null
                : RepaintBoundary(
                    child: CustomPaint(
                      painter: _TimeBar(
                        _clock,
                        _study,
                        _duration,
                        _reduced,
                        context.inks,
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: AspectRatio(
                aspectRatio: 1,
                child: RepaintBoundary(
                  child: Column(
                    children: [
                      for (final start in [0, 2])
                        Row(
                          children: [
                            for (var i = start; i < start + 2; i++)
                              Expanded(
                                child: StampTile(
                                  index: i,
                                  stamp: _copy
                                      ? round.copyAt(i)
                                      : round.original[i],
                                  onPressed: _ready
                                      ? () => widget.onAnswer(i)
                                      : null,
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeBar extends CustomPainter {
  _TimeBar(this.clock, this.study, this.duration, this.reduced, this.inks)
    : super(repaint: clock);

  final EditionInks inks;

  final Animation<double> clock;
  final int study;
  final int duration;
  final bool reduced;
  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final left = max(0.0, study - clock.value * duration);
    final warning = ((1350 - left) / 350).clamp(0.0, 1.0);
    final color = warning < .5
        ? Color.lerp(inks.link, InkColors.orange, warning * 2)
        : Color.lerp(
            InkColors.orange,
            const Color(0xFFD82B21),
            warning * 2 - 1,
          );
    canvas.drawRect(
      Offset.zero & size,
      _paint
        ..color = inks == EditionInks.day
            ? const Color(0xFFD8D1BD)
            : const Color(0xFF3B465F),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        0,
        0,
        reduced ? size.width : size.width * left / study,
        size.height,
      ),
      _paint..color = color!,
    );
  }

  @override
  bool shouldRepaint(_TimeBar old) =>
      clock != old.clock ||
      study != old.study ||
      duration != old.duration ||
      reduced != old.reduced ||
      inks != old.inks;
}
