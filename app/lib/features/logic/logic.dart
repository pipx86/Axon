import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:path_drawing/path_drawing.dart';

import '../../design/exercise_sheet.dart';
import '../../design/halftone.dart';
import '../../design/journal.dart';
import '../../design/palette.dart';
import '../../design/sound.dart';
import '../../training/exercise.dart';

part 'cases.dart';
part 'illustrations.dart';

int casesPerLevel(int level) => _levels[level - 1].length;

_Investigation _caseFor(int level, int seed) =>
    _levels[level - 1][seed % casesPerLevel(level)];

String investigationTitle(int level, int seed) =>
    _caseFor(level, seed).question;

const _letters = ['А', 'Б', 'В'];

class LogicExercise extends StatefulWidget {
  const LogicExercise({super.key, required this.session});

  final ExerciseSession session;

  @override
  State<LogicExercise> createState() => _LogicExerciseState();
}

class _LogicExerciseState extends State<LogicExercise> {
  int? _choice;
  bool _checked = false;
  bool _finished = false;

  _Investigation get _story {
    final session = widget.session;
    return _caseFor(session.level, session.seed);
  }

  void _select(int index) {
    if (_checked || index == _choice) return;
    JournalSound.press.play();
    setState(() => _choice = index);
  }

  void _finish() {
    if (_finished) return;
    setState(() => _finished = true);
    widget.session.onComplete(
      ExerciseScore(
        correct: _story.answer == _choice ? 1 : 0,
        total: 1,
        insight: _story.takeaway,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = _story;
    final session = widget.session;
    if (_checked) {
      final choice = _choice!;
      return ExerciseSheet(
        session: session,
        title: story.headline,
        status: 'Разбор',
        background: InkColors.orange,
        action: IssueAction(session.finishLabel, _finished ? null : _finish),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Caption(
              choice == story.answer
                  ? 'Верно · версия ${_letters[choice]}'
                  : 'Не совсем · версия ${_letters[choice]}',
            ),
            if (choice != story.answer)
              Text(
                story.options[choice].label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            const SizedBox(height: 6),
            Text(story.options[choice].feedback),
            _Evidence(story: story, selection: story.answer),
            Text(
              '${_letters[story.answer]}. ${story.options[story.answer].label}',
              style: const TextStyle(
                fontSize: 22,
                height: 1.15,
                fontWeight: FontWeight.w700,
                letterSpacing: -.6,
              ),
            ),
            const SizedBox(height: 7),
            Text(story.proof),
            const Divider(height: 28, thickness: 1.5, color: InkColors.ink),
            Text(
              story.takeaway,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                height: 1.2,
                letterSpacing: -.4,
              ),
            ),
          ],
        ),
      );
    }

    return ExerciseSheet(
      session: session,
      title: story.question,
      status: 'Твой выбор',
      action: IssueAction(
        'Проверить версию',
        _choice == null ? null : () => setState(() => _checked = true),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(story.setup),
          _Evidence(story: story, selection: _choice, onSelect: _select),
          for (var i = 0; i < story.options.length; i++) ...[
            if (i != 0) const SizedBox(height: 6),
            _Option(
              index: i,
              label: story.options[i].label,
              selected: _choice == i,
              onPressed: () => _select(i),
            ),
          ],
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.index,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final int index;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    inMutuallyExclusiveGroup: true,
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? InkColors.cream : InkColors.ink,
        backgroundColor: selected ? InkColors.ink : Colors.transparent,
        textStyle: const TextStyle(
          fontFamily: 'Onest',
          fontWeight: FontWeight.w700,
          fontSize: 16,
          letterSpacing: -.3,
          height: 1.2,
        ),
        minimumSize: const Size.fromHeight(48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        side: const BorderSide(color: InkColors.ink, width: 1.5),
        animationDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 160),
      ),
      child: Row(
        children: [
          Text(
            _letters[index],
            style: TextStyle(
              fontFamily: 'IBM Plex Mono',
              color: selected ? InkColors.orange : InkColors.blue,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(label)),
          if (selected)
            const Padding(
              padding: EdgeInsets.only(left: 6),
              child: Icon(Icons.check, size: 19, color: InkColors.cream),
            ),
        ],
      ),
    ),
  );
}

class _Evidence extends StatelessWidget {
  const _Evidence({
    required this.story,
    required this.selection,
    this.onSelect,
  });

  final _Investigation story;
  final int? selection;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    final reveal = onSelect == null;
    final linked = story.scene.linked;
    final labels = reveal ? story.findings : story.clues;
    final lettered = linked && labels.length == _letters.length;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Semantics(
        container: true,
        image: true,
        label: reveal ? story.proofImage : story.image,
        excludeSemantics: true,
        child: Stack(
          children: [
            Column(
              children: [
                AspectRatio(
                  aspectRatio: 324 / 132,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _Plate(
                        story.scene,
                        reveal,
                        linked ? selection : null,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Expanded(
                        child: Text(
                          lettered
                              ? '${_letters[i]} · ${labels[i]}'
                              : labels[i],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'IBM Plex Mono',
                            fontSize: 13,
                            height: 1.18,
                            fontWeight: FontWeight.w700,
                            color: reveal ? InkColors.ink : InkColors.blue,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            if (linked && !reveal)
              Positioned.fill(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: FractionallySizedBox(
                    heightFactor: story.scene == _Scene.rails ? .5 : 1,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < labels.length; i++)
                          Expanded(
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => onSelect!(i),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
