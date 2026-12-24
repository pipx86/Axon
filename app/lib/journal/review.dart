import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../design/paper.dart';
import '../design/sound.dart';
import '../features/armor/armor.dart';
import '../features/armor/issue.dart';
import '../features/focus/timed_focus.dart';
import '../features/logic/logic.dart';
import '../features/memory/memory.dart';
import '../training/exercise.dart';
import '../training/journal_log.dart';
import 'components.dart';
import 'format.dart';

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, required this.log, required this.edition});

  final JournalLog log;
  final Edition edition;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  final _results = <Track, ExerciseScore>{};
  final _armor = ArmorController.review();

  @override
  void dispose() {
    _armor.dispose();
    super.dispose();
  }

  Future<void> _repeat(Track track, int level, int? seed, int mask) async {
    if (seed == null) _armor.openCover();
    JournalSound.turnPage();
    final navigator = Navigator.of(context);
    final session = ExerciseSession(
      track: track,
      level: level,
      seed: seed ?? widget.edition.day,
      daily: false,
      reviewMask: mask,
      onExit: () => navigator.pop(),
      onComplete: (score) => navigator.pop(score),
    );
    final result = await navigator.push(
      MaterialPageRoute<ExerciseScore>(
        builder: (_) => switch (track) {
          Track.focus => TimedFocus(session: session),
          Track.memory => MemoryExercise(session: session),
          Track.logic when seed == null => ArmorIssue(
            controller: _armor,
            session: session,
          ),
          Track.logic => LogicExercise(session: session),
        },
      ),
    );
    if (mounted && result != null) setState(() => _results[track] = result);
  }

  Widget _item(Track track, Attempt attempt) {
    final score = attempt.score;
    final day = widget.edition.day;
    final mask = widget.log.reviewMask(day, track);
    final isPlane =
        track == Track.logic && score.insight == ArmorIssue.takeaway;
    final seed = track == Track.logic
        ? reviewedCase(attempt.level, score.insight)
        : day;
    final available = seed != null || isPlane;
    final description = switch (track) {
      Track.logic when isPlane => 'Куда поставить броню?',
      Track.logic when seed != null => investigationTitle(attempt.level, seed),
      Track.logic => 'В архиве остался только вывод.',
      _ when mask == 0 => 'Номера ошибок не сохранились. Повтори этап целиком.',
      Track.focus => 'Только листы с пропущенной подменой.',
      Track.memory => 'Тот же кадр. Только вопросы, в которых была ошибка.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 32, color: context.inks.text, thickness: 1.5),
        Caption(
          'В выпуске: ${score.correct}/${score.total}   /   Ур. ${attempt.level}',
        ),
        const SizedBox(height: 6),
        Headline(track.label, 29),
        const SizedBox(height: 8),
        Text(description),
        if (!available) Text(score.insight),
        if (_results[track] case final result?) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              'На повторе: ${result.correct}/${result.total}',
              style: TextStyle(
                color: context.inks.link,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
        if (available) ...[
          const SizedBox(height: 12),
          IssueAction(
            'Повторить: ${track.label.toLowerCase()}',
            () => _repeat(track, attempt.level, seed, mask),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Paper(
    background: InkColors.cream,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(21, 8, 21, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageLine('Выпуск / ${calendarDate(dateOf(widget.edition.day))}'),
          const SizedBox(height: 16),
          const Headline('Работа над ошибками', 39),
          const SizedBox(height: 12),
          const Text(
            'Выбери, что попробовать ещё раз. Первый результат, серия и марка останутся прежними.',
          ),
          for (final (i, attempt) in widget.edition.attempts.indexed)
            if (attempt.score.correct < attempt.score.total)
              _item(Track.values[i], attempt),
        ],
      ),
    ),
  );
}
