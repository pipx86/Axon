import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../design/paper.dart';
import '../design/sound.dart';
import '../design/wordmark.dart';
import '../features/focus/focus.dart';
import '../training/exercise.dart';
import '../training/journal_log.dart';
import '../training/statistics.dart';
import 'collection.dart';
import 'components.dart';
import 'cover_art.dart';
import 'format.dart';
import 'results.dart';

String _level(Track track, int level) => track == Track.focus
    ? '${FocusPace.values[level - 1].seconds} с'
    : 'Ур. $level';

String _shortDate(int day) {
  final date = dateOf(day);
  return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}';
}

String _fraction(Tally tally) =>
    tally.total == 0 ? '—' : '${tally.correct}/${tally.total}';

class TrackLineup extends StatelessWidget {
  const TrackLineup({
    super.key,
    required this.log,
    required this.history,
    required this.day,
    required this.week,
  });
  final WeeklyReport week;
  final JournalLog log;
  final List<Edition> history;
  final int day;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Headline('По направлениям', 27),
      const SizedBox(height: 7),
      const Text(
        'Верные ответы за 7 дней на уровне последней игры. Выбери направление, чтобы открыть график.',
        style: TextStyle(fontSize: 14),
      ),
      const SizedBox(height: 10),
      Divider(color: context.inks.text, height: 2, thickness: 1.6),
      for (final track in Track.values) _row(context, track),
    ],
  );

  Widget _row(BuildContext context, Track track) {
    final latest = history
        .map((e) => e.attempts[track.index])
        .where((a) => a.rules == Attempt.currentRules)
        .firstOrNull;
    final level = latest?.level ?? log.levelFor(track, day + 1);
    final tally = week.results[track.index][level] ?? (correct: 0, total: 0);
    return Column(
      children: [
        InkWell(
          onTap: () {
            JournalSound.leaf.play();
            final stats = TrackStats(history, track);
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => _TrendPage(
                  track: track,
                  day: day,
                  log: log,
                  initial: level,
                  stats: stats,
                ),
              ),
            );
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 55),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          track.label,
                          style: TextStyle(
                            fontSize: 18,
                            color: context.inks.link,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Caption(_level(track, level)),
                      ],
                    ),
                  ),
                ),
                Semantics(
                  label: tally.total == 0
                      ? 'Нет результатов'
                      : 'Верно ${tally.correct} из ${tally.total}',
                  excludeSemantics: true,
                  child: Text(
                    _fraction(tally),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Icon(Icons.arrow_forward, color: context.inks.link),
              ],
            ),
          ),
        ),
        Divider(color: context.inks.text, height: 1),
      ],
    );
  }
}

class WeeklyLink extends StatelessWidget {
  final List<Edition> history;
  const WeeklyLink({
    required this.history,
    super.key,
    required this.log,
    required this.week,
    required this.day,
  });
  final JournalLog log;
  final WeeklyReport week;
  final int day;

  @override
  Widget build(BuildContext context) => Material(
    color: InkColors.orange,
    textStyle: DefaultTextStyle.of(context).style
        .copyWith(color: InkColors.ink),
    child: InkWell(
      onTap: () {
        JournalSound.leaf.play();
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) =>
                _WeeklyPage(log: log, week: week, day: day, history: history),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            const Expanded(child: Headline('Итоги недели', 24)),
            const SizedBox(width: 8),
            Caption('${week.count} / 7'),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward, color: InkColors.ink),
          ],
        ),
      ),
    ),
  );
}

class _WeeklyPage extends StatelessWidget {
  final List<Edition> history;
  const _WeeklyPage({
    required this.log,
    required this.week,
    required this.day,
    required this.history,
  });
  final JournalLog log;
  final WeeklyReport week;
  final int day;

  @override
  Widget build(BuildContext context) {
    final latest = week.latest;
    return Paper(
      background: InkColors.cream,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          ColoredBox(
            color: context.inks.cover,
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: InkColors.cream),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(21, 8, 21, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const PageLine(
                          'Спецвыпуск',
                          trailing: Wordmark(width: 82),
                        ),
                        const SizedBox(height: 18),
                        Caption(
                          '${calendarDate(dateOf(day - 6))} — ${calendarDate(dateOf(day))}',
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 10,
                          runSpacing: 12,
                          children: [
                            const Headline('Итоги\nнедели', 44),
                            Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: WeeklyPrint(
                                history: latest == null ? const [] : history,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        const Divider(color: InkColors.cream, height: 2),
                        const SizedBox(height: 12),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.end,
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _stat('${week.count}/7', 'Выпусков'),
                            _stat(clock(week.seconds), 'Время с разбором'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Perforation(),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 22, 21, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (latest == null) ...[
                  const Headline('Чистый лист', 32),
                  const SizedBox(height: 12),
                  const Text(
                    'За семь дней пока нет завершённых выпусков. Пройди все три этапа дня — здесь появятся твои результаты и мысль из расследования.',
                  ),
                ] else ...[
                  const Caption('Верные ответы  /  По сложности'),
                  const SizedBox(height: 8),
                  Divider(color: context.inks.text, height: 2, thickness: 1.6),
                  for (final track in Track.values) _breakdown(context, track),
                  if (week.includesArchive)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'Архивные выпуски учитываются во времени и числе выпусков, но их ответы не сравниваются.',
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                  const SizedBox(height: 22),
                  Caption('Из выпуска  /  ${calendarDate(dateOf(latest.day))}'),
                  const SizedBox(height: 10),
                  Text(
                    latest.attempts.last.score.insight,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 22,
                      letterSpacing: -.55,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 20),
                  IssueAction(
                    'Открыть итоги дня',
                    () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => ResultsPage(log: log, day: latest.day),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String title) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [Headline(value, 34), const SizedBox(height: 6), Caption(title)],
  );

  Widget _breakdown(BuildContext context, Track track) {
    final row = week.results[track.index];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.inks.text)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.start,
        spacing: 16,
        runSpacing: 6,
        children: [
          Text(
            track.label,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: context.inks.link,
            ),
          ),
          if (row.isEmpty)
            const Caption('Архив')
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (int i = 1; i <= 3; i++)
                  if (row[i] case final score?)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Caption(
                        '${_level(track, i)}   /   ${_fraction(score)}',
                      ),
                    ),
              ],
            ),
        ],
      ),
    );
  }
}

class _TrendPage extends StatefulWidget {
  const _TrendPage({
    required this.track,
    required this.day,
    required this.log,
    required this.initial,
    required this.stats,
  });
  final Track track;
  final int day;
  final JournalLog log;
  final int initial;
  final TrackStats stats;

  @override
  State<_TrendPage> createState() => _TrendPageState();
}

class _TrendPageState extends State<_TrendPage> {
  int _days = 7;
  late int _levelNumber = widget.initial;

  @override
  Widget build(BuildContext context) {
    final track = widget.track;
    final series = TrackWindow(
      widget.log,
      widget.day,
      _days,
      track,
      _levelNumber,
    );
    final tally = series.tally;
    final stats = widget.stats.levels[_levelNumber - 1];
    final scale = _level(track, _levelNumber);
    return Paper(
      background: InkColors.cream,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(21, 8, 21, 24),
        children: [
          const PageLine('График и рекорды'),
          const SizedBox(height: 15),
          Headline(track.label, 42),
          const SizedBox(height: 8),
          Caption('${track.title}   /   $scale'),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final days in [7, 30]) Expanded(child: _period(days)),
            ],
          ),
          const SizedBox(height: 14),
          Semantics(
            liveRegion: true,
            child: Text(
              tally.total == 0
                  ? 'Нет результатов за этот период'
                  : 'Верно ${tally.correct} из ${tally.total}  ·  ${(100 * tally.correct / tally.total).round()}%',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 20,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _Chart(series.points),
          const SizedBox(height: 10),
          const Text(
            'Точка у основания — 0 верных. Пусто — нет завершённого выпуска.',
            style: TextStyle(fontSize: 13),
          ),
          if (series.points.any(
            (p) => p.kind == DayKind.archive || p.kind == DayKind.otherLevel,
          ))
            const Text(
              'Штрих — другая сложность или архив. Эти ответы не сравниваются.',
              style: TextStyle(fontSize: 13),
            ),
          const SizedBox(height: 20),
          const Caption('Личные рекорды  /  За всё время'),
          const SizedBox(height: 4),
          const Text(
            'Выбери сложность для сравнения.',
            style: TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Divider(color: context.inks.text, height: 2, thickness: 1.5),
          for (final (i, level) in widget.stats.levels.indexed)
            _record(i + 1, level.best),
          const SizedBox(height: 20),
          Caption('Последние 6 выпусков   /   $scale'),
          const SizedBox(height: 10),
          if (stats.count >= 6) ...[
            Wrap(
              spacing: 14,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Headline(_fraction(stats.previous), 30),
                Icon(Icons.arrow_forward, color: context.inks.text),
                Headline(_fraction(stats.recent), 30),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Верные ответы в предыдущих трёх выпусках и в последних трёх. Только на выбранной сложности, независимо от дат графика.',
            ),
          ] else
            Text(
              'Для сравнения двух троек нужны 6 выпусков на этой сложности. Сейчас: ${stats.count}.',
            ),
          const SizedBox(height: 20),
          const Text(
            'Это результаты заданий, а не оценка способностей. В рекордах и сравнении учитываются только выпуски с известными текущими правилами.',
            style: TextStyle(fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _period(int days) {
    final active = _days == days;
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? context.inks.link : context.inks.paper,
        animationDuration: Duration.zero,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: context.inks.link, width: 1.5),
        ),
        child: InkWell(
          onTap: () {
            if (active) return;
            JournalSound.press.play();
            setState(() => _days = days);
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(6),
            child: Text(
              '$days дней',
              style: TextStyle(
                color: active ? context.inks.paper : context.inks.link,
                fontFamily: 'Onest',
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _record(int level, PersonalBest? best) {
    final active = level == _levelNumber;
    return Semantics(
      selected: active,
      button: true,
      child: InkWell(
        onTap: () {
          if (active) return;
          JournalSound.press.play();
          setState(() => _levelNumber = level);
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: context.inks.text)),
          ),
          child: Row(
            children: [
              Icon(
                active
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: active ? context.inks.link : context.inks.text,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      _level(widget.track, level),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (best != null)
                      Caption(
                        '${_shortDate(best.day)}.${dateOf(best.day).year}',
                      ),
                    Text(
                      best == null
                          ? '—'
                          : '${best.score.correct}/${best.score.total}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: context.inks.link,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart(this.points);
  final List<DayPoint> points;

  String get _summary {
    final text = StringBuffer('Точность по дням. ');
    for (final point in points) {
      final score = point.score;
      if (point.kind == DayKind.missed) continue;
      text.write('${calendarDate(dateOf(point.day))}: ');
      text.write(switch (point.kind) {
        DayKind.missed => '',
        DayKind.partial => 'выпуск не закончен',
        DayKind.otherLevel => 'другая сложность',
        DayKind.archive => 'архив',
        DayKind.scored => '${score!.correct} из ${score.total}',
      });
      text.write('. ');
    }
    return text.toString();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: _summary,
    excludeSemantics: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 130,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [Caption('100%'), Caption('50%'), Caption('0%')],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            children: [
              const SizedBox(height: 8),
              CustomPaint(
                painter: _Plot(points, context.inks),
                size: const Size(double.infinity, 114),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Caption(_shortDate(points.first.day)),
                  if (MediaQuery.textScalerOf(context).scale(12) < 16)
                    Caption(_shortDate(points[points.length ~/ 2].day)),
                  Caption(_shortDate(points.last.day)),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Plot extends CustomPainter {
  const _Plot(this.points, this.inks);
  final EditionInks inks;
  final List<DayPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / points.length;
    final pen = Paint()
      ..color = inks.line
      ..strokeWidth = 1;
    for (final y in [0.0, size.height / 2, size.height]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), pen);
    }
    for (final (i, point) in points.indexed) {
      final x = unit * (i + .5);
      final score = point.score;
      if (score != null) {
        final height = size.height * score.correct / score.total;
        if (height == 0) {
          canvas.drawCircle(Offset(x, size.height), 3, pen..color = inks.link);
        } else {
          final bar = Rect.fromLTRB(
            x - unit * .32,
            size.height - height,
            x + unit * .32,
            size.height,
          );
          canvas.drawRect(bar, pen..color = inks.link);
          canvas.drawRect(
            Rect.fromLTWH(bar.left, bar.top, bar.width, 3),
            pen..color = InkColors.orange,
          );
        }
      } else if (point.kind == DayKind.archive ||
          point.kind == DayKind.otherLevel) {
        canvas.drawLine(
          Offset(x - 2, size.height - 4),
          Offset(x + 2, size.height - 12),
          pen
            ..color = inks.text
            ..strokeWidth = 1.8,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Plot oldDelegate) =>
      points != oldDelegate.points || inks != oldDelegate.inks;
}
