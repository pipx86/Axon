import 'package:audioplayers/audioplayers.dart';

final class SoundPlayer {
  SoundPlayer(this.file, {this.loop = false});
  final String file;
  final bool loop;
  final _player = AudioPlayer();

  static final _context = AudioContextConfig(
    respectSilence: true,
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();

  bool get playing => _player.state == PlayerState.playing;

  Future<void> resume() async {
    if (_player.source == null) {
      await _player.setAudioContext(_context);
      await _player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
      await _player.setSource(AssetSource('sounds/$file'));
    }
    await _player.resume();
  }

  Future<void> pause() => _player.pause();
  Future<void> dispose() => _player.dispose();
}
