import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../design/preferences.dart';
import '../design/sound.dart';

class JournalControls extends StatelessWidget {
  const JournalControls({super.key, required this.music});
  final JournalMusic music;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: music,
    builder: (context, _) => IconButton(
      tooltip: 'Звук и оформление',
      color: InkColors.cream,
      icon: Icon(music.enabled ? Icons.music_note_rounded : Icons.tune_rounded),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        constraints: const BoxConstraints(maxWidth: 440),
        shape: const RoundedRectangleBorder(),
        builder: (_) => _Controls(music),
      ),
    ),
  );
}

class _Controls extends StatefulWidget {
  const _Controls(this.music);
  final JournalMusic music;

  @override
  State<_Controls> createState() => _ControlsState();
}

class _ControlsState extends State<_Controls> {
  bool _temporary = false;

  Future<void> _change(ReaderOptions option, bool value) async {
    try {
      final saved = option.save(value);
      if (option == ReaderOptions.effects && value) JournalSound.press.play();
      await saved;
    } on Exception {
      if (mounted) setState(() => _temporary = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final music = widget.music;
    final inks = context.inks;
    Widget row(
      IconData icon,
      String name,
      String note,
      bool checked,
      ValueChanged<bool> change,
    ) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      activeThumbColor: inks.paper,
      activeTrackColor: inks.link,
      secondary: Icon(icon, color: inks.link),
      title: Text(
        name,
        style: TextStyle(color: inks.text, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(note, style: TextStyle(color: inks.text, fontSize: 13)),
      value: checked,
      onChanged: change,
    );
    return Material(
      color: inks.paper,
      animationDuration: Duration.zero,
      textStyle: TextStyle(color: inks.text, fontFamily: 'Onest'),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: ListenableBuilder(
            listenable: Listenable.merge([music, ReaderOptions.effects]),
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(child: Headline('Звук и оформление', 26)),
                    IconButton(
                      tooltip: 'Закрыть',
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close, color: inks.text),
                    ),
                  ],
                ),
                Divider(color: inks.text, thickness: 1.5),
                row(
                  Icons.dark_mode_outlined,
                  'Ночной выпуск',
                  'Тёмная бумага, тёплый текст',
                  ReaderOptions.night.value,
                  (v) => _change(ReaderOptions.night, v),
                ),
                Divider(color: inks.line),
                row(
                  Icons.volume_down_outlined,
                  'Звуки интерфейса',
                  'Выбор и переходы',
                  ReaderOptions.effects.value,
                  (v) => _change(ReaderOptions.effects, v),
                ),
                Divider(color: inks.line),
                row(
                  Icons.music_note_outlined,
                  'Музыка на фоне',
                  music.failed
                      ? 'Не удалось воспроизвести. Включи ещё раз.'
                      : 'First Light Particles · Yoiyami',
                  music.enabled,
                  music.toggle,
                ),
                const SizedBox(height: 8),
                Text(
                  _temporary
                      ? 'Настройки действуют до закрытия приложения.'
                      : 'При новом запуске музыка выключена.',
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
