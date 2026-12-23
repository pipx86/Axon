import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Reading preferences survive a journal reset.
final class ReaderOptions extends ValueNotifier<bool> {
  ReaderOptions._(this._key) : super(false);
  final String _key;
  static final _store = SharedPreferencesAsync();
  static final night = ReaderOptions._('axon.night');
  static final sound = ReaderOptions._('axon.journalSound');

  static Future<void> restore() async {
    await Future.wait([night._load(), sound._load()]);
  }

  // Build 18 split the old switch. Don't turn a partial opt-in into both sounds.
  static Future<bool> _previousSound() async {
    final answer = await _store.getString('axon.answerSound');
    final pages = await _store.getBool('axon.pages');
    if (answer != null) return answer == 'pencil' && pages == true;
    return pages != false && await _store.getBool('axon.sound') == true;
  }

  Future<void> _load() async {
    try {
      final saved = await _store.getBool(_key);
      value = saved ?? (this == sound && await _previousSound());
    } on Exception {
      value = false;
    }
  }

  Future<void> save(bool next) async {
    value = next;
    await _store.setBool(_key, next);
  }
}
