import 'dart:async';

import 'package:axon/features/logic/logic.dart';
import 'package:axon/training/exercise.dart';
import 'package:axon/training/journal_log.dart';
import 'package:axon/training/statistics.dart';
import 'package:flutter_test/flutter_test.dart';

class _Disk implements JournalStore {
  String? contents;
  String? misses;

  @override
  Future<String?> readMisses() async => misses;

  @override
  Future<void> writeMisses(String data) async => misses = data;
  Completer<void>? blocked;
  bool offline = false;

  @override
  Future<String?> readLog() async => contents;

  @override
  Future<void> writeLog(String data) async {
    await blocked?.future;
    if (offline) throw Exception('Storage offline');
    contents = data;
  }

  @override
  Future<void> eraseLog() async {
    contents = null;
    misses = null;
  }
}

Attempt _result(int level, int correct, {int total = 5}) => Attempt(
  level,
  ExerciseScore(correct: correct, total: total, insight: 'Пример'),
  30,
);

void main() {
  test('Missing or damaged question index falls back to the full exercise without locking history', () async {
    for (final raw in [
      null,
      '{',
      '{"100:focus:1:1":8}',
      '{"100:focus:1:1":3}',
    ]) {
      final disk = _Disk()
        ..contents = '{"100":[[1,2,3,7,"Вывод",1]]}'
        ..misses = raw;
      final log = JournalLog(disk);
      await log.restore();
      expect(log.readFailed, isFalse);
      expect(log.edition(100).correct, 2);
      expect(log.reviewMask(100, Track.focus), 0);
    }
  });

  test(
    'Duplicate callbacks and skipped steps do not change a saved first score',
    () async {
      final disk = _Disk()..blocked = Completer<void>();
      final log = JournalLog(disk);
      log.record(10, Track.memory, _result(1, 4));
      log.record(10, Track.focus, _result(1, 1));
      log.record(10, Track.focus, _result(1, 5));
      log.record(10, Track.memory, _result(1, 2));
      disk.blocked!.complete();
      await log.saved;
      final reopened = JournalLog(disk);
      await reopened.restore();
      expect(reopened.edition(10).attempts.length, 2);
      expect(reopened.edition(10).complete, isFalse);
      expect(reopened.streak(10), 0);
      reopened.record(10, Track.logic, _result(1, 1, total: 1));
      final edition = reopened.edition(10);
      expect(edition.correct, 4);
      expect(edition.accuracy, 36);
      expect(edition.seconds, 90);
      expect(reopened.streak(10), 1);
      expect(reopened.firstCase(11), isFalse);
    },
  );

  test(
    'Calendar boundary, missed days, and partial days preserve streak rules',
    () {
      final log = JournalLog(_Disk());
      final before = dayOf(DateTime(2024, 2, 28, 23, 59));
      final after = dayOf(DateTime(2024, 3, 1));
      expect(after - before, 2);
      expect(dateOf(before + 1).day, 29);
      for (final day in [before, before + 1, after + 2]) {
        for (final track in Track.values) {
          log.record(day, track, _result(1, 3));
        }
      }
      log.record(after, Track.focus, _result(1, 5));
      expect(log.streak(after), 2);
      expect(log.streak(after + 1), 0);
      expect(log.streak(after + 2), 1);
      expect(log.bestStreak(after + 2), 2);
      expect(log.completedThrough(before).length, 1);
    },
  );

  test('Levels adapt per direction only after completed issues; caps and 50/80 thresholds', () {
    final log = JournalLog(_Disk());
    for (var day = 1; day <= 6; day++) {
      final level = log.levelFor(Track.focus, day);
      expect(level, [1, 1, 2, 2, 3, 3][day - 1]);
      log.record(day, Track.focus, _result(level, 4));
      log.record(day, Track.memory, _result(1, 1, total: 2));
      log.record(day, Track.logic, _result(1, 0, total: 1));
    }
    expect(log.levelFor(Track.focus, 7), 3);
    expect(log.levelFor(Track.memory, 7), 1);
    expect(log.levelFor(Track.logic, 7), 1);
    log.record(7, Track.focus, _result(3, 2));
    expect(log.levelFor(Track.focus, 8), 3);
    log.record(7, Track.memory, _result(1, 4));
    log.record(7, Track.logic, _result(1, 1));
    expect(log.levelFor(Track.focus, 8), 2);
    expect(log.levelFor(Track.focus, 7), 3);
    log.record(8, Track.focus, _result(2, 1, total: 2));
    log.record(8, Track.memory, _result(1, 4));
    log.record(8, Track.logic, _result(1, 4));
    expect(log.levelFor(Track.focus, 9), 2);
    expect(log.levelFor(Track.memory, 9), 2);
  });

  test('Eight daily investigations are distinct across all binary answer paths, even with gaps', () async {
    for (var mask = 0; mask < 256; mask++) {
      final disk = _Disk();
      final log = JournalLog(disk);
      final seen = <String>{};
      for (var i = 0; i < 8; i++) {
        final day = 20000 + i * 4;
        final level = log.levelFor(Track.logic, day);
        final seed = log.investigationSeed(day, level);
        expect(seed == null, i == 0);
        if (seed != null) {
          expect(
            seen.add(investigationTitle(level, seed)),
            isTrue,
            reason: 'answers=$mask, issue=$i, level=$level',
          );
        }
        log.record(day, Track.focus, _result(1, 0));
        log.record(day, Track.memory, _result(1, 0));
        expect(log.investigationSeed(day, level), seed);
        log.record(day, Track.logic, _result(level, (mask >> i) & 1, total: 1));
      }
      await log.saved;
    }
  });

  test(
    'Unreadable data is preserved until explicit erase, then saving can resume',
    () async {
      for (final broken in [
        '{',
        '{"10":[[0,8,1,0,"x"]]}',
        '{"10":[null]}',
        '{"10":[[1,1,1,0,"x","bad"]]}',
        '{"10":[[1,1,1,0,"x",1,1]]}',
      ]) {
        final disk = _Disk()..contents = broken;
        final log = JournalLog(disk);
        await log.restore();
        expect(log.readFailed, isTrue);
        log.record(11, Track.focus, _result(1, 1));
        await log.saved;
        expect(disk.contents, broken);
        await log.clear();
        expect(log.edition(11).attempts, isEmpty);
        log.record(11, Track.focus, _result(1, 3));
        await log.saved;
        expect(log.readFailed, isFalse);
        final reopened = JournalLog(disk);
        await reopened.restore();
        expect(reopened.edition(11).correct, 3);
      }
    },
  );

  test('Unknown and untagged rules stay in history across a new write, not in records', () async {
    final disk = _Disk()
      ..contents =
          '{"70":[[1,3,3,4,"a"],[1,3,3,6,"b"],[1,1,1,2,"c"]],'
          '"71":[[1,2,3,9,"a",999],[1,3,3,9,"b",999],[1,1,1,2,"c",999]],'
          '"72":[[1,2,3,9,"a"]]}';
    final log = JournalLog(disk);
    await log.restore();
    expect(log.levelFor(Track.memory, 72), 2);
    log.record(72, Track.memory, _result(2, 1));
    log.record(72, Track.logic, _result(2, 0, total: 1));
    await log.saved;
    final reopened = JournalLog(disk);
    await reopened.restore();
    final history = reopened.completedThrough(72);
    expect(reopened.streak(72), 3);
    expect(reopened.firstCase(73), isFalse);
    expect(history[1].attempts.first.rules, 999);
    expect(history.last.attempts.first.rules, isNull);
    expect(TrackStats(history, Track.focus).levels.first.best, isNull);
    expect(
      TrackWindow(reopened, 72, 7, Track.focus, 1).points.last.kind,
      DayKind.archive,
    );
    expect(TrackStats(history, Track.memory).levels[1].best?.score.correct, 1);
    expect(WeeklyReport(history, 72).results[Track.logic.index], {
      2: (correct: 0, total: 1),
    });
    expect(WeeklyReport(history, 72).count, 3);
  });

  test('Calendar windows separate a real zero from a gap, unfinished day, other pace and future issue', () {
    final log = JournalLog(_Disk());
    for (final day in [70, 71, 93, 94, 95, 98, 99, 101]) {
      log.record(
        day,
        Track.focus,
        _result(day == 95 ? 2 : 1, day == 99 ? 0 : 2, total: 3),
      );
      if (day == 98) continue;
      log.record(day, Track.memory, _result(2, 4));
      log.record(day, Track.logic, _result(1, 1, total: 1));
    }
    final week = TrackWindow(log, 100, 7, Track.focus, 1);
    expect(week.points.map((p) => p.kind), [
      DayKind.scored,
      DayKind.otherLevel,
      DayKind.missed,
      DayKind.missed,
      DayKind.partial,
      DayKind.scored,
      DayKind.missed,
    ]);
    expect(week.tally, (correct: 2, total: 6));
    expect(week.points[5].score!.correct, 0);
    expect(TrackWindow(log, 100, 30, Track.focus, 1).tally, (
      correct: 6,
      total: 12,
    ));
    final report = WeeklyReport(log.completedThrough(100), 100);
    expect(report.latest!.day, 99);
    expect(report.seconds, 270);
    expect(report.results.first, {1: week.tally, 2: (correct: 2, total: 3)});
    expect(report.results[1], {2: (correct: 12, total: 15)});
  });

  test('Two triples and all-time best use only the selected logic level', () {
    final log = JournalLog(_Disk());
    for (final (i, correct) in [2, 0, 1, 0, 1, 1, 1, 1].indexed) {
      final day = 100 + 10 * i;
      log.record(day, Track.focus, _result(1, 2, total: 3));
      log.record(day, Track.memory, _result(2, 4));
      log.record(
        day,
        Track.logic,
        i == 2 ? _result(2, 1, total: 1) : _result(3, correct, total: 2),
      );
    }
    final atFive = TrackStats(log.completedThrough(150), Track.logic);
    expect(atFive.levels[2].count, 5);
    final afterSeven = TrackStats(log.completedThrough(170), Track.logic);
    expect(afterSeven.levels[1].best!.score.total, 1);
    final hard = afterSeven.levels[2];
    expect(hard.best!.day, 100);
    expect(hard.previous, (correct: 1, total: 6));
    expect(hard.recent, (correct: 3, total: 6));
  });

  test(
    'Failed save can be retried; erase waits until pending writes finish',
    () async {
      final disk = _Disk()..offline = true;
      final log = JournalLog(disk);
      log.record(1, Track.focus, _result(1, 3));
      await log.saved;
      expect(log.writeFailed, isTrue);
      disk.offline = false;
      await log.retry();
      expect(log.writeFailed, isFalse);
      final reopened = JournalLog(disk);
      await reopened.restore();
      expect(reopened.edition(1).correct, 3);
      disk.blocked = Completer<void>();
      reopened.record(1, Track.memory, _result(1, 4));
      final erasing = reopened.clear();
      disk.blocked!.complete();
      await erasing;
      expect(disk.contents, isNull);
    },
  );
}
