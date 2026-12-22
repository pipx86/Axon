import 'dart:math' show max;

import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../design/paper.dart';
import '../training/exercise.dart';
import '../training/journal_log.dart';
import 'collection.dart';
import 'components.dart';
import 'format.dart';

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key, required this.log, required this.day});
  final JournalLog log;
  final int day;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: log,
    builder: (context, _) {
      final edition = log.edition(day);
      final history = log.completedThrough(max(day, dayOf(DateTime.now())));
      final index = history.indexWhere((item) => item.day == day);
      final previous = history.skip(index + 1);
      final best =
          previous.isNotEmpty &&
          previous.every((d) => edition.accuracy > d.accuracy);
      final change = previous.isEmpty
          ? null
          : edition.accuracy - previous.first.accuracy;
      return Paper(
        background: InkColors.orange,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(21, 8, 21, 24),
          children: [
            PageLine('Итоги дня', trailing: Caption(calendarDate(dateOf(day)))),
            const SizedBox(height: 18),
            const Headline('Выпуск\nпройден', 48),
            const SizedBox(height: 18),
            _Score(edition.correct, edition.total, edition.seconds),
            if (change != null) ...[
              const SizedBox(height: 12),
              Text(
                '${best ? 'Личный рекорд! ' : ''}${change > 0 ? '+' : ''}$change п. п. к предыдущему выпуску.',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(height: 18),
            const Divider(color: InkColors.ink, thickness: 1.5),
            for (final (index, item) in edition.attempts.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      Track.values[index].label,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Wrap(
                      spacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Caption('Ур. ${item.level}'),
                        Text('${item.score.correct}/${item.score.total}'),
                        Caption(clock(item.seconds)),
                      ],
                    ),
                  ],
                ),
              ),
            const Divider(color: InkColors.ink, thickness: 1.5),
            const SizedBox(height: 14),
            Caption('Мысль дня  /  ${pluralDays(log.streak(day))} подряд'),
            const SizedBox(height: 10),
            Text(
              edition.attempts.last.score.insight,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                height: 1.2,
                letterSpacing: -.6,
              ),
            ),
            const SizedBox(height: 18),
            AlbumLink(history: history, highlight: history.length - 1 - index),
            const SizedBox(height: 18),
            if (log.readFailed || log.writeFailed)
              SaveNotice(readError: log.readFailed, onRetry: log.retry),
            IssueAction(
              'В журнал',
              () => Navigator.of(context).popUntil((route) => route.isFirst),
            ),
          ],
        ),
      );
    },
  );
}

class PracticeResult extends StatelessWidget {
  const PracticeResult({super.key, required this.track, required this.attempt});
  final Track track;
  final Attempt attempt;

  @override
  Widget build(BuildContext context) => Paper(
    background: InkColors.cream,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(21, 8, 21, 24),
      children: [
        const PageLine('Свободный режим'),
        const SizedBox(height: 22),
        Headline(track.label, 44),
        const SizedBox(height: 22),
        _Score(attempt.score.correct, attempt.score.total, attempt.seconds),
        const Divider(color: InkColors.ink, thickness: 1.5, height: 36),
        Caption('Уровень ${attempt.level}  ·  На заметку'),
        const SizedBox(height: 12),
        Text(
          attempt.score.insight,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 22),
        const Text('Свободная тренировка не меняет статистику выпуска дня.'),
        const SizedBox(height: 22),
        IssueAction('К другим заданиям', () => Navigator.pop(context)),
        TextButton(
          onPressed: () =>
              Navigator.of(context).popUntil((route) => route.isFirst),
          child: const Text('В журнал'),
        ),
      ],
    ),
  );
}

class _Score extends StatelessWidget {
  const _Score(this.correct, this.total, this.seconds);
  final int correct;
  final int total;
  final int seconds;

  @override
  Widget build(BuildContext context) {
    Widget number(String value, String label) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Headline(value, 35),
        const SizedBox(height: 6),
        Caption(label),
      ],
    );
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 16,
      runSpacing: 16,
      children: [
        number('$correct/$total', 'Верно'),
        number('${(100 * correct / total).round()}%', 'Точность'),
        number(clock(seconds), 'Время'),
      ],
    );
  }
}
