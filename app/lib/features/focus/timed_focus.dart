import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../design/journal.dart';
import '../../design/palette.dart';
import '../../design/paper.dart';
import '../../design/sound.dart';
import '../../design/wordmark.dart';
import 'album.dart';
import 'focus.dart';

class TimedFocus extends StatefulWidget {
  const TimedFocus({super.key});

  @override
  State<TimedFocus> createState() => _TimedFocusState();
}

class _TimedFocusState extends State<TimedFocus> {
  static const _seconds = [6, 4, 3];
  List<AlbumRound>? _album;
  int _index = 0;
  int _score = 0;
  int? _choice;

  void _start() {
    if (_album != null && _choice == null) return;
    setState(() {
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
    if (_choice == null || _album == null) return;
    setState(() {
      _choice = null;
      _index++;
    });
  }

  @override
  Widget build(BuildContext context) => Paper(
    background: InkColors.cream,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final width = bounds.maxWidth;
        final gap = bounds.maxHeight < 650 ? 12.0 : 20.0;
        final round = _album?[_index];
        final last = _index == _seconds.length - 1;
        return Padding(
          padding: EdgeInsets.fromLTRB(width * .052, 6, width * .052, gap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      InkColors.blue,
                      BlendMode.srcIn,
                    ),
                    child: Wordmark(width: width * .23),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Caption(
                        round == null
                            ? 'Внимание / Проба'
                            : '0${_index + 1} / 03',
                      ),
                    ),
                  ),
                  if (round != null)
                    IconButton(
                      tooltip: 'На обложку',
                      color: InkColors.ink,
                      onPressed: () => setState(() => _album = null),
                      icon: const Icon(Icons.close),
                    )
                  else
                    const SizedBox(height: 48),
                ],
              ),
              const Divider(height: 2, thickness: 1.5, color: InkColors.ink),
              SizedBox(height: gap),
              if (round != null && _choice == null)
                Expanded(
                  child: _TimedSheet(
                    round: round,
                    seconds: _seconds[_index],
                    onAnswer: _answer,
                  ),
                )
              else ...[
                Expanded(
                  child: SingleChildScrollView(
                    key: ValueKey(round),
                    child: round == null
                        ? const _Introduction()
                        : _Comparison(
                            round: round,
                            choice: _choice!,
                            score: last ? _score : null,
                          ),
                  ),
                ),
                SizedBox(height: gap),
                if (round == null)
                  IssueAction('Начать', _start)
                else if (last)
                  IssueAction('Сыграть ещё раз', _start)
                else
                  IssueAction(
                    _index == 0 ? 'Второй раунд' : 'Третий раунд',
                    _next,
                  ),
              ],
            ],
          ),
        );
      },
    ),
  );
}

class _Introduction extends StatelessWidget {
  const _Introduction();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Headline('Найди подмену', 40),
      const SizedBox(height: 14),
      const Text(
        'Запомни четыре марки. Они на миг исчезнут. Когда вернутся, выбери ту, где изменилась одна деталь.',
      ),
      const SizedBox(height: 20),
      ExcludeSemantics(
        child: AspectRatio(
          aspectRatio: 1.8,
          child: ColoredBox(
            color: InkColors.blue,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Positioned.fill(
                  right: -40,
                  top: -40,
                  child: Align(
                    alignment: Alignment.topRight,
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: InkColors.orange,
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final (i, motif) in [
                      Motif.mill,
                      Motif.lighthouse,
                    ].indexed)
                      Expanded(
                        child: Transform.translate(
                          offset: Offset(i == 0 ? 12 : -12, 0),
                          child: Transform.rotate(
                            angle: i == 0 ? -.2 : .18,
                            child: StampTile(
                              index: i,
                              stamp: (motif: motif, large: false, small: true),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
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
