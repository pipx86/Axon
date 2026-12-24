import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'exercise.dart';

// Calendar days, not elapsed 24-hour periods: DST must not break a streak.
int dayOf(DateTime local) => DateTime.utc(
  local.year,
  local.month,
  local.day,
).difference(DateTime.utc(1970)).inDays;

DateTime dateOf(int day) => DateTime.utc(1970).add(Duration(days: day));

abstract interface class JournalStore {
  Future<String?> readLog();
  Future<void> writeLog(String data);
  Future<String?> readMisses();
  Future<void> writeMisses(String data);
  Future<void> eraseLog();
}

@immutable
class Attempt {
  const Attempt(
    this.level,
    this.score,
    this.seconds, {
    this.rules = currentRules,
  });

  // Independent of the build number. Unlabelled scores predate comparable
  // records; never upgrade them just because another stage was saved.
  static const currentRules = 1;
  final int? rules;

  final int level;
  final ExerciseScore score;
  final int seconds;

  int get accuracy => (100 * score.correct / score.total).round();

  List<Object> encode() => [
    level,
    score.correct,
    score.total,
    seconds,
    score.insight,
    ?rules,
  ];

  static Attempt decode(Object? data) {
    if (data is! List) throw const FormatException('Неверные данные задания');
    if (data
        case [
          int level,
          int correct,
          int total,
          int seconds,
          String insight,
          ...,
        ]
        when (data.length == 5 || (data.length == 6 && data[5] is int)) &&
            level >= 1 &&
            level <= 3 &&
            total > 0 &&
            correct >= 0 &&
            correct <= total &&
            seconds >= 0) {
      return Attempt(
        level,
        ExerciseScore(correct: correct, total: total, insight: insight),
        seconds,
        rules: data.length == 5 ? null : data[5] as int,
      );
    }
    throw const FormatException('Неверные данные задания');
  }
}

@immutable
class Edition {
  const Edition(this.day, this.attempts);

  final int day;
  final List<Attempt> attempts;

  bool get complete => attempts.length == Track.values.length;
  int get seconds => attempts.fold(0, (n, item) => n + item.seconds);
  int get correct => attempts.fold(0, (n, item) => n + item.score.correct);
  int get total => attempts.fold(0, (n, item) => n + item.score.total);
  int get accuracy => total == 0 ? 0 : (100 * correct / total).round();
}

class JournalLog extends ChangeNotifier {
  JournalLog(this._store);

  final JournalStore _store;
  final _days = <int, Edition>{};
  // Keep the five/six-field history readable by earlier builds.
  final _misses = <String, int>{};

  String _key(int day, Track track, Attempt attempt) =>
      '$day:${track.name}:${attempt.level}:${attempt.rules}';

  int reviewMask(int day, Track track) {
    final attempt = edition(day).attempts[track.index];
    if (attempt.rules != Attempt.currentRules || track == Track.logic) return 0;
    final total = track == Track.focus ? 3 : 2 * attempt.level + 1;
    final mask = _misses[_key(day, track, attempt)] ?? 0;
    if (attempt.score.total != total || mask <= 0 || mask >= 1 << total) {
      return 0;
    }
    var missed = 0;
    for (var n = mask; n != 0; n >>= 1) {
      missed += n & 1;
    }
    return missed == total - attempt.score.correct ? mask : 0;
  }

  Future<void> _writes = Future.value();
  bool _readFailed = false;
  bool _writeFailed = false;

  bool get readFailed => _readFailed;
  bool get writeFailed => _writeFailed;
  Edition edition(int day) => _days[day] ?? Edition(day, const []);

  int? get firstRecordedDay =>
      _days.isEmpty ? null : _days.keys.reduce((a, b) => a < b ? a : b);

  List<Edition> completedThrough(int day) =>
      _days.values.where((item) => item.complete && item.day <= day).toList()
        ..sort((a, b) => b.day.compareTo(a.day));

  // The aircraft is the reader's first investigation, not a daily repeat.
  bool firstCase(int day) =>
      !_days.values.any((e) => e.day < day && e.complete);

  // Only finished issues advance the rotation for their own level.
  // The first complete issue is always the aircraft, not a catalogue case.
  int? investigationSeed(int day, int level) {
    int? first;
    var count = 0;
    for (final entry in _days.values) {
      if (!entry.complete || entry.day >= day) continue;
      if (first == null || entry.day < first) first = entry.day;
      if (entry.attempts.last.level == level) count++;
    }
    if (first == null) return null;
    return first + count;
  }

  int levelFor(Track track, int day) {
    Attempt? latest;
    for (final entry in _lastTwo(day)) {
      final a = entry.attempts[track.index];
      if (latest == null) {
        if (a.accuracy < 50) return a.level > 1 ? a.level - 1 : 1;
        if (a.accuracy < 80 || a.level == 3) return a.level;
        latest = a;
      } else {
        return a.level == latest.level && a.accuracy >= 80
            ? latest.level + 1
            : latest.level;
      }
    }
    return latest?.level ?? 1;
  }

  Iterable<Edition> _lastTwo(int day) sync* {
    Edition? first;
    Edition? second;
    for (final entry in _days.values) {
      if (!entry.complete || entry.day >= day) continue;
      if (first == null || entry.day > first.day) {
        second = first;
        first = entry;
      } else if (second == null || entry.day > second.day) {
        second = entry;
      }
    }
    if (first != null) yield first;
    if (second != null) yield second;
  }

  int streak(int day) {
    var date = edition(day).complete ? day : day - 1;
    var count = 0;
    while (_days[date]?.complete ?? false) {
      count++;
      date--;
    }
    return count;
  }

  int bestStreak(int day) {
    var best = 0;
    var run = 0;
    int? newer;
    for (final e in completedThrough(day)) {
      run = newer == e.day + 1 ? run + 1 : 1;
      if (run > best) best = run;
      newer = e.day;
    }
    return best;
  }

  Future<void> restore() async {
    try {
      final raw = await _store.readLog();
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      final restored = <int, Edition>{};
      for (final entry in decoded.entries) {
        final day = int.parse(entry.key);
        final items = entry.value;
        if (day.abs() > 1000000 ||
            items is! List ||
            items.isEmpty ||
            items.length > Track.values.length) {
          throw const FormatException();
        }
        restored[day] = Edition(
          day,
          List.unmodifiable(items.map(Attempt.decode)),
        );
      }
      _days.addAll(restored);
    } on Exception {
      // Never replace an unreadable history with an empty one.
      _readFailed = true;
      return;
    }
    try {
      final raw = await _store.readMisses();
      if (raw == null) return;
      if (jsonDecode(raw) case Map<String, dynamic> entries) {
        for (final entry in entries.entries) {
          if (entry.value case int mask) _misses[entry.key] = mask;
        }
      }
    } on Exception {
      // A damaged optional index must not lock or invalidate day history.
      _misses.clear();
    }
  }

  /// Each exercise owns exactly one slot. Back, replays and stale callbacks
  /// cannot replace a first score or advance a different slot.
  void record(int day, Track track, Attempt attempt) {
    final current = edition(day);
    if (current.attempts.length != track.index) return;
    _days[day] = Edition(
      day,
      List.unmodifiable([...current.attempts, attempt]),
    );
    final mask = attempt.score.missedMask;
    if (mask != 0) _misses[_key(day, track, attempt)] = mask;
    if (!_readFailed) _save(includeMisses: mask != 0);
    notifyListeners();
  }

  Future<void> get saved => _writes;

  Future<void> _save({required bool includeMisses}) {
    final snapshot = jsonEncode({
      for (final item in _days.values)
        '${item.day}': item.attempts.map((a) => a.encode()).toList(),
    });
    // Serialise device writes, including retries, to keep the newest checkpoint.
    return _writes = _writes.then((_) async {
      final wasFailed = _writeFailed;
      try {
        await _store.writeLog(snapshot);
        if ((includeMisses || _writeFailed) && _misses.isNotEmpty) {
          await _store.writeMisses(jsonEncode(_misses));
        }
        _writeFailed = false;
      } on Exception {
        _writeFailed = true;
      }
      if (wasFailed != _writeFailed) notifyListeners();
    });
  }

  Future<void> retry() => _save(includeMisses: true);

  Future<void> clear() async {
    await _writes;
    await _store.eraseLog();
    _days.clear();
    _misses.clear();
    _readFailed = false;
    _writeFailed = false;
    notifyListeners();
  }
}
