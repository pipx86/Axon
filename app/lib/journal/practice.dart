import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../design/paper.dart';
import '../features/armor/armor.dart';
import '../features/armor/issue.dart';
import '../features/focus/focus.dart';
import '../features/logic/logic.dart';
import '../training/exercise.dart';
import '../training/journal_log.dart';
import '../training/run.dart';
import 'components.dart';

class PracticePage extends StatefulWidget {
  const PracticePage({
    super.key,
    required this.armor,
    required this.log,
    required this.day,
  });
  final ArmorController armor;
  final JournalLog log;
  final int day;

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> {
  Track _track = Track.focus;
  late int _level = widget.log.levelFor(_track, widget.day);
  int _seed = Random().nextInt(1 << 30);
  int _case = 0;

  late final _dailyLevel = widget.log.levelFor(Track.logic, widget.day);
  late final _dailySeed = widget.log.investigationSeed(widget.day, _dailyLevel);
  bool get _inProgress => !widget.log.edition(widget.day).complete;

  bool get _isDailyCase =>
      _inProgress &&
      _dailySeed != null &&
      _level == _dailyLevel &&
      _case == _dailySeed % casesPerLevel(_level);

  bool _acceptedPreviews = false;

  Future<bool> _confirmPreview({required bool today}) async {
    if (!today && _acceptedPreviews) return true;
    final open = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: InkColors.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: Headline(today ? 'Это дело дня' : 'Заглянуть вперёд?', 26),
        contentTextStyle: Theme.of(dialog).textTheme.bodyLarge
            ?.copyWith(color: InkColors.ink),
        content: Text(
          today
              ? 'В свободном режиме ты увидишь разбор заранее. Ответ не пойдёт в зачёт выпуска.'
              : 'Дела из каталога могут попасть в будущие выпуски. Если хочешь сохранить интригу, выбери внимание или память.',
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: InkColors.blue),
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Не раскрывать'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: InkColors.ink,
              foregroundColor: InkColors.cream,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Всё равно открыть'),
          ),
        ],
      ),
    );
    if (!mounted || open != true) return false;
    _acceptedPreviews = true;
    return true;
  }

  void _open(Widget child) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => child));

  @override
  Widget build(BuildContext context) => Paper(
    background: InkColors.cream,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(21, 8, 21, 24),
      children: [
        const PageLine('Свободный режим'),
        const SizedBox(height: 22),
        const Headline('Что будем\nтренировать?', 39),
        const SizedBox(height: 16),
        const Text(
          'Выбери одно задание. Здесь можно пробовать сколько угодно раз — серия и статистика дня не изменятся.',
        ),
        const SizedBox(height: 18),
        for (final track in Track.values)
          TrackLine(
            track: track,
            label: track.title,
            selected: track == _track,
            onTap: () => setState(() {
              _track = track;
              _level = widget.log.levelFor(track, widget.day);
              _case = 0;
            }),
          ),
        const SizedBox(height: 24),
        if (_track == Track.focus) ...[
          const Text(
            'Запомни четыре марки и найди изменённую, когда они вернутся. Три раунда в одном темпе.',
          ),
          const SizedBox(height: 16),
          FocusLevels(
            value: FocusPace.values[_level - 1],
            onChanged: (pace) => setState(() => _level = pace.level),
          ),
        ] else ...[
          const Caption('Сложность'),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, bounds) {
              final stack =
                  bounds.maxWidth <
                  16 * MediaQuery.textScalerOf(context).scale(14);
              return Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 1; i <= 3; i++)
                    SizedBox(
                      width: stack
                          ? bounds.maxWidth
                          : (bounds.maxWidth - 12) / 3,
                      child: Semantics(
                        selected: _level == i,
                        child: OutlinedButton(
                          onPressed: () => setState(() {
                            _level = i;
                            _case = 0;
                          }),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            minimumSize: const Size(0, 48),
                            side: const BorderSide(
                              color: InkColors.ink,
                              width: 1.5,
                            ),
                            backgroundColor: _level == i ? InkColors.ink : null,
                            foregroundColor: _level == i
                                ? InkColors.cream
                                : InkColors.ink,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          child: Text(['Легко', 'Средне', 'Сложно'][i - 1]),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            child: Text(switch ((_track, _level)) {
              (Track.memory, 1) => 'Три вопроса о крупных деталях.',
              (Track.memory, 2) =>
                'Пять вопросов. Запоминай и сочетания деталей.',
              (Track.memory, _) =>
                'Семь вопросов. Две пары деталей и мелкие приметы.',
              (Track.logic, 1) => 'Один вопрос по схеме.',
              (Track.logic, 2) => 'Один вопрос. Свяжи несколько условий.',
              _ => 'Два вопроса по одной схеме. Разбор после обоих ответов.',
            }, style: const TextStyle(fontSize: 14)),
          ),
        ],
        if (_track == Track.logic) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              IconButton(
                tooltip: 'Предыдущее дело',
                onPressed: () =>
                    setState(() => _case = (_case - 1) % casesPerLevel(_level)),
                icon: const Icon(Icons.arrow_back),
              ),
              Expanded(
                child: Center(
                  child: Caption(
                    'Дело ${_case + 1} из ${casesPerLevel(_level)}',
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Следующее дело',
                onPressed: () =>
                    setState(() => _case = (_case + 1) % casesPerLevel(_level)),
                icon: const Icon(Icons.arrow_forward),
              ),
            ],
          ),
          Semantics(
            liveRegion: true,
            child: Headline(
              _isDailyCase
                  ? 'Дело дня скрыто'
                  : investigationTitle(_level, _case),
              28,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isDailyCase
                ? 'Пройди выпуск или выбери другое дело, чтобы не узнать ответ заранее.'
                : 'Эти дела могут встретиться в следующих выпусках.',
            style: const TextStyle(fontSize: 14),
          ),
        ],
        const SizedBox(height: 20),
        IssueAction('Начать: ${_track.label.toLowerCase()}', () async {
          if (_track == Track.logic &&
              !await _confirmPreview(today: _isDailyCase)) {
            return;
          }
          final seed = _track == Track.logic ? _case : _seed++;
          _open(
            TrainingRun.practice(
              practice: (track: _track, seed: seed, level: _level),
            ),
          );
        }),
        const SizedBox(height: 26),
        const Divider(color: InkColors.ink, thickness: 1.5),
        const Caption('Архив  /  Логика  /  № 01'),
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: InkColors.blue,
            alignment: Alignment.centerLeft,
            padding: EdgeInsets.zero,
          ),
          onPressed: () async {
            if (_inProgress &&
                _dailySeed == null &&
                !await _confirmPreview(today: true)) {
              return;
            }
            widget.armor.openCover();
            _open(ArmorIssue(controller: widget.armor));
          },
          icon: const Icon(Icons.flight),
          label: const Text(
            'Куда поставить броню?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
}
