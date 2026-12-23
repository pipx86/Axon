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
  int? _firstChoice;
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

  void _confirm() {
    if (_choice == null || _checked) return;
    setState(() {
      if (_story.twist != null && _firstChoice == null) {
        _firstChoice = _choice;
        _choice = null;
      } else {
        _checked = true;
      }
    });
  }

  void _finish() {
    if (_finished) return;
    setState(() => _finished = true);
    final story = _story;
    final twist = story.twist;
    final firstRight = story.answer == (_firstChoice ?? _choice);
    widget.session.onComplete(
      ExerciseScore(
        correct: (firstRight ? 1 : 0) + (twist?.answer == _choice ? 1 : 0),
        total: twist == null ? 1 : 2,
        insight: story.takeaway,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = _story;
    final session = widget.session;
    final twist = story.twist;
    if (_checked) {
      final choice = _firstChoice ?? _choice!;
      return ExerciseSheet(
        session: session,
        title: story.headline,
        status: 'Разбор',
        background: InkColors.orange,
        action: IssueAction(session.finishLabel, _finished ? null : _finish),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (twist != null) ...[
              Text(
                story.question,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
            ],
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
            if (twist != null) ...[
              Divider(height: 28, thickness: 1.5, color: context.inks.text),
              Text(
                twist.question,
                style: const TextStyle(
                  fontSize: 22,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Caption(
                _choice == twist.answer
                    ? 'Верно · второй шаг'
                    : 'Не совсем · второй шаг',
              ),
              if (_choice != twist.answer)
                Text('Твой ответ: ${twist.options[_choice!].label}'),
              const SizedBox(height: 6),
              Text(twist.options[_choice!].feedback),
              const SizedBox(height: 10),
              Text(
                'Ответ: ${twist.options[twist.answer].label}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(twist.proof),
            ],
            Divider(height: 28, thickness: 1.5, color: context.inks.text),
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

    final followUp = _firstChoice == null ? null : twist;
    final options = followUp?.options ?? story.options;
    final continues = twist != null && followUp == null;
    return ExerciseSheet(
      session: session,
      title: followUp?.question ?? story.question,
      status: twist == null ? 'Твой выбор' : 'Шаг ${continues ? 1 : 2}/2',
      action: IssueAction(
        continues ? 'Ко второму вопросу' : 'Проверить версию',
        _choice == null ? null : _confirm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(followUp?.setup ?? story.setup),
          _Evidence(
            story: story,
            selection: followUp == null ? _choice : null,
            onSelect: followUp == null ? _select : null,
          ),
          for (var i = 0; i < options.length; i++) ...[
            if (i != 0) const SizedBox(height: 6),
            _Option(
              index: i,
              label: options[i].label,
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
        foregroundColor: selected ? context.inks.paper : context.inks.text,
        backgroundColor: selected ? context.inks.text : Colors.transparent,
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
        side: BorderSide(color: context.inks.text, width: 1.5),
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
              color: selected ? context.inks.paper : context.inks.link,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(label)),
          SizedBox(
            width: 25,
            child: selected
                ? Icon(Icons.check, size: 19, color: context.inks.paper)
                : null,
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
    // A follow-up still needs the original evidence, without the solution
    // or the first question's tap targets.
    final reveal = onSelect == null && selection != null;
    final linked = story.scene.linked;
    final labels = reveal ? story.findings : story.clues;
    final lettered = linked && labels.length == _letters.length;
    final stacked =
        MediaQuery.textScalerOf(context).scale(13) > 18 &&
        labels.any((label) => label.length > 7);
    Widget labelAt(int i) {
      final label = Text(
        lettered ? '${_letters[i]} · ${labels[i]}' : labels[i],
        textAlign: stacked ? TextAlign.left : TextAlign.center,
        style: TextStyle(
          fontFamily: 'IBM Plex Mono',
          fontSize: 13,
          height: 1.25,
          fontWeight: FontWeight.w700,
          color: reveal ? context.inks.text : context.inks.link,
        ),
      );
      if (!linked || onSelect == null) return label;
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onSelect!(i),
          child: label,
        ),
      );
    }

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
                    child: ColoredBox(
                      color: reveal ? InkColors.orange : InkColors.cream,
                      child: CustomPaint(
                        painter: _Plate(
                          story.scene,
                          reveal,
                          linked ? selection : null,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                if (stacked)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      for (var i = 0; i < labels.length; i++) labelAt(i),
                    ],
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < labels.length; i++)
                        Expanded(child: labelAt(i)),
                    ],
                  ),
              ],
            ),
            if (linked && onSelect != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: AspectRatio(
                  aspectRatio: 324 / 132,
                  child: FractionallySizedBox(
                    alignment: Alignment.bottomCenter,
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
