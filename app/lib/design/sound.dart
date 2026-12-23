import 'dart:async';

import 'package:flutter/foundation.dart';

import 'player_native.dart' if (dart.library.js_interop) 'player_web.dart';
import 'preferences.dart';

/// Only a deliberate answer or page turn makes a sound, never the score.
final class JournalSound {
  JournalSound._(this._file);
  final String _file;
  static final _pencil = JournalSound._('press.wav');
  static final _page = JournalSound._('leaf.wav');

  static void answer() => unawaited(_pencil._play());
  static void turnPage() => unawaited(_page._play());

  SoundPlayer? _player;
  bool _starting = false;

  Future<void> _play() async {
    if (!ReaderOptions.sound.value || _starting || _player?.playing == true) {
      return;
    }
    _starting = true;
    final player = _player ??= SoundPlayer(_file);
    try {
      await player.resume();
    } on Exception catch (error) {
      debugPrint('Звук Axon недоступен: $error');
      ReaderOptions.sound.value = false;
      _player = null;
      await player.dispose();
    } finally {
      _starting = false;
    }
  }
}
