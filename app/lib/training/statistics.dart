import 'exercise.dart';
import 'journal_log.dart';

typedef Tally = ({int correct, int total});
typedef PersonalBest = ({int day, ExerciseScore score});

enum DayKind { missed, partial, archive, otherLevel, scored }

typedef DayPoint = ({int day, DayKind kind, ExerciseScore? score});

class WeeklyReport {
  WeeklyReport(List<Edition> history, int day) {
    for (final issue in history) {
      if (issue.day < day - 6) break;
      latest ??= issue;
      count++;
      seconds += issue.seconds;
      for (final (i, attempt) in issue.attempts.indexed) {
        if (attempt.rules != Attempt.currentRules) {
          includesArchive = true;
          continue;
        }
        final row = results[i];
        final prior = row[attempt.level];
        row[attempt.level] = (
          correct: (prior?.correct ?? 0) + attempt.score.correct,
          total: (prior?.total ?? 0) + attempt.score.total,
        );
      }
    }
  }

  int count = 0;
  int seconds = 0;
  bool includesArchive = false;
  Edition? latest;
  final results = [for (final _ in Track.values) <int, Tally>{}];
}

class TrackWindow {
  TrackWindow(JournalLog log, int day, int days, Track track, int level)
    : points = List.generate(days, (i) {
        final date = day - days + 1 + i;
        final issue = log.edition(date);
        final attempt = issue.complete ? issue.attempts[track.index] : null;
        final kind = switch (attempt) {
          null when issue.attempts.isEmpty => DayKind.missed,
          null => DayKind.partial,
          _ when attempt.rules != Attempt.currentRules => DayKind.archive,
          _ when attempt.level != level => DayKind.otherLevel,
          _ => DayKind.scored,
        };
        return (
          day: date,
          kind: kind,
          score: kind == DayKind.scored ? attempt!.score : null,
        );
      }, growable: false) {
    var right = 0, questions = 0;
    for (final p in points) {
      if (p.score case final score?) {
        right += score.correct;
        questions += score.total;
      }
    }
    tally = (correct: right, total: questions);
  }

  final List<DayPoint> points;
  late final Tally tally;
}

// One pass over completedThrough(day), newest first. The calendar selector
// changes the chart, not all-time records or the last six comparable issues.
class TrackStats {
  TrackStats(List<Edition> history, Track track) {
    for (final issue in history) {
      final attempt = issue.attempts[track.index];
      if (attempt.rules != Attempt.currentRules) continue;
      final bucket = levels[attempt.level - 1];
      bucket._add(issue.day, attempt.score);
    }
  }

  final levels = List.generate(3, (_) => LevelStats._(), growable: false);
}

class LevelStats {
  LevelStats._();
  PersonalBest? best;
  int count = 0;
  Tally recent = (correct: 0, total: 0);
  Tally previous = (correct: 0, total: 0);

  void _add(int day, ExerciseScore score) {
    final top = best?.score;
    if (top == null || score.correct * top.total > top.correct * score.total) {
      best = (day: day, score: score);
    }
    if (count < 6) {
      final group = count < 3 ? recent : previous;
      final sum = (
        correct: group.correct + score.correct,
        total: group.total + score.total,
      );
      if (count < 3) {
        recent = sum;
      } else {
        previous = sum;
      }
    }
    count++;
  }
}
