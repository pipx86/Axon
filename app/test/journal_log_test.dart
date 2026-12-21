import 'dart:async';

import 'package:axon/features/logic/logic.dart';
import 'package:axon/training/exercise.dart';
import 'package:axon/training/journal_log.dart';
import 'package:flutter_test/flutter_test.dart';

class _Disk implements JournalStore {
  String? contents;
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
  }
}

Attempt _result(int level, int correct, {int total = 5}) => Attempt(
  level,
  ExerciseScore(correct: correct, total: total, insight: 'Пример'),
  30,
);

void main() {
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
      for (final broken in ['{', '{"10":[[0,8,1,0,"x"]]}', '{"10":[null]}']) {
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
