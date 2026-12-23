import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../training/exercise.dart';
import '../training/journal_log.dart';
import '../training/pilot.dart';
import '../training/statistics.dart';
import 'collection.dart';
import 'components.dart';
import 'format.dart';
import 'results.dart';
import 'trends.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.log,
    required this.day,
    required this.onAlbum,
    required this.onAbout,
  });
  final VoidCallback onAlbum;
  final VoidCallback onAbout;
  final JournalLog log;
  final int day;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: log,
    builder: (context, _) {
      final history = log.completedThrough(day);
      final week = WeeklyReport(history, day);
      final streak = log.streak(day);
      void open(Widget page) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => page),
      );
      return ListView(
        primary: true,
        padding: const EdgeInsets.fromLTRB(21, 8, 21, 24),
        children: [
          PageLine(
            'Мой прогресс',
            section: true,
            trailing: IconButton(
              tooltip: 'Об Axon и данных',
              onPressed: onAbout,
              icon: const Icon(Icons.settings_outlined),
            ),
          ),
          const SizedBox(height: 20),
          Headline(
            streak == 0 ? 'Твоя серия' : '${pluralDays(streak)}\nподряд',
            44,
          ),
          const SizedBox(height: 20),
          const Caption('Последние 7 дней'),
          const SizedBox(height: 12),
          Row(
            spacing: 4,
            children: [
              for (int i = 6; i >= 0; i--)
                Expanded(
                  child: _DayStamp(
                    edition: log.edition(day - i),
                    today: i == 0,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          WeeklyLink(log: log, week: week, day: day, history: history),
          const SizedBox(height: 22),
          TrackLineup(log: log, history: history, day: day, week: week),
          const SizedBox(height: 16),
          Text(
            history.isEmpty
                ? 'Заверши три задания дня, чтобы получить первую марку и увидеть результат. Свободный режим не учитывается.'
                : 'Серия и альбом учитывают все завершённые выпуски. В графики попадают только результаты с известными текущими правилами.',
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 18),
          AlbumLink(history: history, onOpen: onAlbum),
          const SizedBox(height: 18),
          _Metric('Лучшая серия', pluralDays(log.bestStreak(day))),
          _Metric('Всего выпусков', '${history.length}'),
          Divider(height: 34, color: context.inks.text, thickness: 1.5),
          const Headline('Твой уровень', 27),
          const SizedBox(height: 10),
          for (final track in Track.values)
            _Metric(track.label, '${log.levelFor(track, day + 1)} из 3'),
          const SizedBox(height: 10),
          const Text(
            'Два выпуска подряд с точностью от 80% на одном уровне повышают его. Ниже 50% — снижают на один. В «Найди подмену» это рекомендация: перед стартом можно выбрать другой уровень.',
            style: TextStyle(fontSize: 14),
          ),
          if (history.isNotEmpty) ...[
            Divider(height: 34, color: context.inks.text, thickness: 1.5),
            const Caption('Последние выпуски'),
            for (final item in history.take(7))
              InkWell(
                onTap: () {
                  Pilot.feature('history');
                  open(ResultsPage(log: log, day: item.day));
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          calendarDate(dateOf(item.day)),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Caption('${item.accuracy}%   ${clock(item.seconds)}'),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward, size: 18),
                    ],
                  ),
                ),
              ),
          ],
          const SizedBox(height: 20),
          IssueAction('Об Axon и данных', onAbout),
        ],
      );
    },
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 4,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            height: 1.2,
            fontWeight: FontWeight.w700,
            color: context.inks.link,
          ),
        ),
      ],
    ),
  );
}

class _DayStamp extends StatelessWidget {
  const _DayStamp({required this.edition, required this.today});
  final Edition edition;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final date = dateOf(edition.day);
    return Semantics(
      label: '${calendarDate(date)}: ${edition.attempts.length} из 3',
      excludeSemantics: true,
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Caption(weekdays[date.weekday - 1]),
          ),
          const SizedBox(height: 5),
          AspectRatio(
            aspectRatio: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: edition.complete
                    ? InkColors.blue
                    : edition.attempts.isNotEmpty
                    ? InkColors.orange
                    : context.inks.paper,
                shape: BoxShape.circle,
                border: Border.all(
                  width: today ? 2 : 1,
                  color: today ? context.inks.link : context.inks.text,
                ),
              ),
              child: Center(
                child: edition.complete
                    ? const Icon(Icons.check, size: 18, color: InkColors.cream)
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${date.day}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: edition.attempts.isNotEmpty
                                ? InkColors.ink
                                : context.inks.text,
                          ),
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
