import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AnswerSound { silent, pencil, wood }

// Reading preferences survive a journal reset.
final class ReaderOptions<T> extends ValueNotifier<T> {
  ReaderOptions._(super.value, this._read, this._write);
  final Future<T> Function() _read;
  final Future<void> Function(T) _write;
  static final _store = SharedPreferencesAsync();

  static ReaderOptions<bool> _switch(String key) => ReaderOptions._(
    false,
    () async => await _store.getBool(key) ?? false,
    (value) => _store.setBool(key, value),
  );

  static final night = _switch('axon.night');
  static final pages = _switch('axon.pages');
  static final answer = ReaderOptions._(AnswerSound.silent, () async {
    final name = await _store.getString('axon.answerSound');
    // Previously one opt-in covered all effects. Never opt into page turns.
    if (name == null && await _store.getBool('axon.sound') == true) {
      return AnswerSound.pencil;
    }
    return AnswerSound.values.where((v) => v.name == name).firstOrNull ??
        AnswerSound.silent;
  }, (value) => _store.setString('axon.answerSound', value.name));

  static Future<void> restore() async {
    await Future.wait([night._load(), pages._load(), answer._load()]);
  }

  Future<void> _load() async {
    try {
      value = await _read();
    } on Exception {
      // Storage unavailable: keep the local default.
    }
  }

  Future<void> save(T next) async {
    value = next;
    await _write(next);
  }
}
