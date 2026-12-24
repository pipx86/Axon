import 'dart:math' show max;

import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../design/paper.dart';
import '../training/exercise.dart';
import '../training/journal_log.dart';
import '../training/pilot.dart';
import 'collection.dart';
import 'components.dart';
import 'format.dart';
import 'navigation.dart';
import 'review.dart';

class ResultsPage extends StatelessWidget {
  const ResultsPage({
    super.key,
    required this.log,
    required this.day,
    this.justCompleted = false,
  });
  final bool justCompleted;
  final JournalLog log;
  final int day;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: log,
    builder: (context, _) {
      final edition = log.edition(day);
      final history = log.completedThrough(max(day, dayOf(DateTime.now())));
      final index = history.indexWhere((item) => item.day == day);
      return Paper(
        background: InkColors.orange,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageLine(
                'Итоги дня',
                trailing: Caption(calendarDate(dateOf(day))),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (_, bounds) =>
                    Headline('Выпуск пройден', bounds.maxWidth * .124),
              ),
              const SizedBox(height: 14),
              if (log.readFailed || log.writeFailed)
                SaveNotice(readError: log.readFailed, onRetry: log.retry),
              AlbumLink(
                history: history,
                highlight: history.length - 1 - index,
                justCompleted: justCompleted,
              ),
              const SizedBox(height: 14),
              _Score(edition.correct, edition.total, edition.seconds),
              const SizedBox(height: 14),
              _Stages(edition, log.streak(day)),
              if (edition.correct < edition.total)
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => ReviewPage(log: log, edition: edition),
                    ),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: context.inks.text,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Работа над ошибками'),
                ),
              const SizedBox(height: 14),
              IssueAction('В журнал', () => returnToJournal(context)),
            ],
          ),
        ),
      );
    },
  );
}

class _Stages extends StatefulWidget {
  const _Stages(this.edition, this.streak);

  final Edition edition;
  final int streak;

  @override
  State<_Stages> createState() => _StagesState();
}

class _StagesState extends State<_Stages> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final rule = Divider(height: 2, color: context.inks.text, thickness: 1.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        rule,
        Semantics(
          expanded: _expanded,
          button: true,
          child: InkWell(
            onTap: () {
              if (!_expanded) Pilot.feature('review');
              setState(() => _expanded = !_expanded);
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 50),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'По этапам',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Caption('${pluralDays(widget.streak)} подряд'),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _expanded ? Icons.remove : Icons.add,
                    color: context.inks.text,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_expanded) ...[
          for (final (index, item) in widget.edition.attempts.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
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
          const SizedBox(height: 6),
        ],
        rule,
      ],
    );
  }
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
        Divider(color: context.inks.text, thickness: 1.5, height: 36),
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
          onPressed: () => returnToJournal(context),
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
