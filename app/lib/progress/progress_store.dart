import 'package:shared_preferences/shared_preferences.dart';

abstract interface class ProgressStore {
  Future<bool> hasCompleted();
  Future<void> complete();
}

final class LocalProgressStore implements ProgressStore {
  static const _key = 'issue.armor.v1.completed';
  final _preferences = SharedPreferencesAsync();

  @override
  Future<bool> hasCompleted() async =>
      await _preferences.getBool(_key) ?? false;

  @override
  Future<void> complete() => _preferences.setBool(_key, true);
}
