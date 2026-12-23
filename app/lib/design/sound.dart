import 'dart:async';

import 'package:flutter/foundation.dart';

import 'player_native.dart' if (dart.library.js_interop) 'player_web.dart';
import 'preferences.dart';

/// One short response per gesture. Don't queue sounds during fast taps.
final class JournalSound {
  JournalSound._(this._file);
  final String _file;
  static final press = JournalSound._('press.wav');
  static final leaf = JournalSound._('leaf.wav');

  SoundPlayer? _player;
  bool _starting = false;

  void play() {
    if (ReaderOptions.effects.value && !_starting) unawaited(_play());
  }

  Future<void> _play() async {
    _starting = true;
    final player = _player ??= SoundPlayer(_file);
    try {
      if (!player.playing) await player.resume();
    } on Exception catch (error) {
      debugPrint('Звук Axon недоступен: $error');
      ReaderOptions.effects.value = false;
      _player = null;
      await player.dispose();
    } finally {
      _starting = false;
    }
  }
}

/// Session only: no autoplay or audio downloads on launch. Pausing keeps the
/// current position. Reconcile rapid taps and visibility changes after each await.
final class JournalMusic extends ChangeNotifier {
  SoundPlayer? _player;
  bool _enabled = false;
  bool _foreground = true;
  bool _busy = false;
  bool _disposed = false;
  bool _failed = false;

  bool get enabled => _enabled;
  bool get failed => _failed;
  bool get _wanted => enabled && _foreground && !_disposed;

  set foreground(bool visible) {
    if (visible == _foreground) return;
    _foreground = visible;
    if (enabled) unawaited(_sync());
  }

  void toggle(bool play) {
    _enabled = play;
    _failed = false;
    notifyListeners();
    unawaited(_sync());
  }

  Future<void> _sync() async {
    if (_busy) return;
    _busy = true;
    final player = _player ??= SoundPlayer('first-light.mp3', loop: true);
    try {
      bool requested;
      do {
        requested = _wanted;
        if (requested) {
          await player.resume();
        } else {
          await player.pause();
        }
      } while (!_disposed && requested != _wanted);
    } on Exception catch (error) {
      debugPrint('Музыка Axon недоступна: $error');
      _player = null;
      _enabled = false;
      _failed = true;
      if (!_disposed) notifyListeners();
    } finally {
      _busy = false;
      if (_disposed || _player == null) await player.dispose();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (!_busy) unawaited(_player?.dispose());
    super.dispose();
  }
}
