import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Reading preferences survive a journal reset. Music is opt-in per session.
final class ReaderOptions extends ValueNotifier<bool> {
  ReaderOptions._(this._key) : super(false);
  final String _key;
  static final night = ReaderOptions._('axon.night');
  static final effects = ReaderOptions._('axon.sound');
  static final _store = SharedPreferencesAsync();

  static Future<void> restore() async {
    await Future.wait([night._load(), effects._load()]);
  }

  Future<void> _load() async {
    try {
      value = await _store.getBool(_key) ?? false;
    } on Exception {
      value = false;
    }
  }

  Future<void> save(bool enabled) async {
    value = enabled;
    await _store.setBool(_key, enabled);
  }
}
