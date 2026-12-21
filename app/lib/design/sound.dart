import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'palette.dart';

/// These very short, local samples are played only in response to a gesture.
/// Keep at most one prepared player per sound for the life of the app.
final class JournalSound {
  JournalSound._(this.name);
  final String name;
  static final press = JournalSound._('press');
  static final leaf = JournalSound._('leaf');

  static const _key = 'axon.sound';
  static final _enabled = ValueNotifier(false);
  static final _preferences = SharedPreferencesAsync();
  static final _context = AudioContextConfig(
    respectSilence: true,
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();

  AudioPlayer? _player;
  bool _starting = false;

  static Future<void> restore() async {
    try {
      _enabled.value = await _preferences.getBool(_key) ?? false;
    } on Exception {
      // Private browsing may disable storage. Do not opt in on a read error.
      _enabled.value = false;
    }
  }

  static Future<void> _toggle(BuildContext context) async {
    _enabled.value = !_enabled.value;
    if (_enabled.value) press.play();
    try {
      await _preferences.setBool(_key, _enabled.value);
    } on Exception {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Настройка звука действует до закрытия приложения.'),
          ),
        );
      }
    }
  }

  void play() {
    if (_enabled.value && !_starting) unawaited(_play());
  }

  Future<void> _play() async {
    _starting = true;
    final player = _player ??= AudioPlayer();
    try {
      if (player.source == null) {
        if (!kIsWeb) await player.setAudioContext(_context);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource('sounds/$name.wav'));
      }
      if (_enabled.value && player.state != PlayerState.playing) {
        await player.resume();
      }
    } on Exception catch (error) {
      // Playback permissions and audio devices may change between gestures.
      debugPrint('Звук Axon недоступен: $error');
      _enabled.value = false;
    } finally {
      _starting = false;
    }
  }
}

class SoundSwitch extends StatelessWidget {
  const SoundSwitch({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: JournalSound._enabled,
    builder: (context, enabled, _) => Semantics(
      toggled: enabled,
      child: IconButton(
        tooltip: enabled ? 'Выключить звук' : 'Включить звук',
        onPressed: () => JournalSound._toggle(context),
        color: InkColors.cream,
        icon: Icon(
          enabled ? Icons.volume_up_outlined : Icons.volume_off_outlined,
        ),
      ),
    ),
  );
}
