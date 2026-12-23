import 'dart:js_interop';

import 'package:web/web.dart' as web;

// Start directly in the tap handler, without waiting for canplay or requiring
// the Web Audio API. The browser streams the local asset on demand.
final class SoundPlayer {
  SoundPlayer(String file, {bool loop = false})
    : _audio = web.HTMLAudioElement()
        ..loop = loop
        ..src = 'assets/assets/sounds/$file';

  final web.HTMLAudioElement _audio;
  bool get playing => !_audio.paused && !_audio.ended;

  Future<void> resume() async {
    try {
      await _audio.play().toDart;
    } catch (error) {
      // A rejected play() promise carries a JS DOMException, not a Dart Exception.
      if (error is Error) rethrow;
      throw Exception('Не удалось воспроизвести аудио: $error');
    }
  }

  Future<void> pause() async => _audio.pause();

  Future<void> dispose() async {
    _audio.pause();
    _audio.removeAttribute('src');
    _audio.load();
  }
}
