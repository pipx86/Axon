import 'package:shared_preferences/shared_preferences.dart';

import '../training/journal_log.dart';

abstract interface class ProgressStore {
  Future<bool> hasCompleted();
  Future<void> complete();
}

final class LocalProgressStore implements ProgressStore, JournalStore {
  static const _key = 'issue.armor.v1.completed';
  static const _journal = 'axon.journal.v1';
  static const _misses = 'axon.missed.v1';
  final _preferences = SharedPreferencesAsync();

  @override
  Future<bool> hasCompleted() async =>
      await _preferences.getBool(_key) ?? false;

  @override
  Future<void> complete() => _preferences.setBool(_key, true);

  @override
  Future<String?> readLog() => _preferences.getString(_journal);

  @override
  Future<void> writeLog(String data) => _preferences.setString(_journal, data);

  @override
  Future<String?> readMisses() => _preferences.getString(_misses);

  @override
  Future<void> writeMisses(String data) =>
      _preferences.setString(_misses, data);

  @override
  Future<void> eraseLog() =>
      _preferences.clear(allowList: {_key, _journal, _misses});
}
