import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../design/preferences.dart';
import '../design/sound.dart';
import 'components.dart';

class JournalControls extends StatelessWidget {
  const JournalControls({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Звук и оформление',
    color: InkColors.cream,
    icon: const Icon(Icons.tune_rounded),
    onPressed: () => showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 440),
      shape: const RoundedRectangleBorder(),
      builder: (_) => const _Controls(),
    ),
  );
}

class _Controls extends StatefulWidget {
  const _Controls();

  @override
  State<_Controls> createState() => _ControlsState();
}

class _ControlsState extends State<_Controls> {
  bool _temporary = false;

  Future<void> _change<T>(ReaderOptions<T> option, T value) async {
    if (option.value == value) return;
    try {
      await option.save(value);
    } on Exception {
      if (mounted) setState(() => _temporary = true);
    }
  }

  @override
  Widget build(BuildContext context) {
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
            listenable: Listenable.merge([
              ReaderOptions.answer,
              ReaderOptions.pages,
            ]),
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
                const SizedBox(height: 10),
                const Caption('При выборе ответа'),
                const SizedBox(height: 10),
                JournalChoices(
                  labels: const ['Тишина', 'Карандаш', 'Дерево'],
                  selected: ReaderOptions.answer.value.index,
                  onSelect: (index) {
                    _change(ReaderOptions.answer, AnswerSound.values[index]);
                    // Preview even on reselect, within the original WebKit tap.
                    JournalSound.answer();
                  },
                ),
                const SizedBox(height: 8),
                const Text(
                  'Нажми на вариант, чтобы послушать.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 10),
                Divider(color: inks.line),
                row(
                  Icons.menu_book_outlined,
                  'Шелест страниц',
                  'В начале занятия, между этапами и при смене листа в альбоме',
                  ReaderOptions.pages.value,
                  (value) {
                    _change(ReaderOptions.pages, value);
                    if (value) JournalSound.turnPage();
                  },
                ),
                if (_temporary)
                  const Text(
                    'Настройки действуют до закрытия приложения.',
                    style: TextStyle(fontSize: 14),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
