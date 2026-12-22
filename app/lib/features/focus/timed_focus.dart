import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../design/journal.dart';
import '../../design/palette.dart';
import '../../design/sound.dart';
import '../../training/exercise.dart';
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
  late List<AlbumRound>? _album = widget.session == null
      ? null
      : generateTimedAlbum(widget.session!.seed);
  bool _finished = false;
  int _index = 0;
  int _score = 0;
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
    JournalSound.press.play();
    setState(() {
      _choice = index;
      if (index == _album![_index].target) _score++;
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
      heading: '0${_index + 1} / 03',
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
          : SingleChildScrollView(
              child: _Comparison(
                round: round,
                choice: _choice!,
                score: last ? _score : null,
              ),
            ),
    );
  }
}

class _Comparison extends StatelessWidget {
  const _Comparison({
    required this.round,
    required this.choice,
    required this.score,
  });

  final AlbumRound round;
  final int choice;
  final int? score;

  @override
  Widget build(BuildContext context) {
    final before = round.original[round.target];
    final correct = choice == round.target;
    Widget example(String label, Color mark, Stamp stamp) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox.square(dimension: 10, child: ColoredBox(color: mark)),
              const SizedBox(width: 7),
              Flexible(child: Caption(label)),
            ],
          ),
          const SizedBox(height: 6),
          StampTile(index: round.target, stamp: stamp),
          const SizedBox(height: 8),
          Text(
            round.difference(stamp),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Caption('Марка № ${round.target + 1} · ${before.motif.title}'),
        const SizedBox(height: 10),
        Headline(correct ? 'Верно!' : 'Подмена здесь', 35),
        if (!correct) ...[
          const SizedBox(height: 12),
          Text(
            'Твой выбор — «${round.original[choice].motif.title}». На этой марке всё как в оригинале.',
          ),
        ],
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            example('Было', InkColors.blue, before),
            example('Стало', InkColors.orange, round.replacement),
          ],
        ),
        if (score != null) ...[
          const Divider(height: 32, thickness: 1.5, color: InkColors.ink),
          Caption('С первого раза: $score из 3'),
        ],
      ],
    );
  }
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
                      painter: _TimeBar(_clock, _study, _duration, _reduced),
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
  _TimeBar(this.clock, this.study, this.duration, this.reduced)
    : super(repaint: clock);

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
        ? Color.lerp(InkColors.blue, InkColors.orange, warning * 2)
        : Color.lerp(
            InkColors.orange,
            const Color(0xFFD82B21),
            warning * 2 - 1,
          );
    canvas.drawRect(
      Offset.zero & size,
      _paint..color = const Color(0xFFD8D1BD),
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
      reduced != old.reduced;
}
