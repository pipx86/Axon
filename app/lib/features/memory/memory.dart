import 'package:material_ui/material_ui.dart';

import '../../design/exercise_sheet.dart';
import '../../design/journal.dart';
import '../../design/palette.dart';
import '../../design/sound.dart';
import '../../training/exercise.dart';
import 'artwork.dart';
import 'scene.dart';

class MemoryExercise extends StatefulWidget {
  const MemoryExercise({super.key, required this.session});

  final ExerciseSession session;

  @override
  State<MemoryExercise> createState() => _MemoryExerciseState();
}

class _MemoryExerciseState extends State<MemoryExercise> {
  late final _scene = StationScene(
    seed: widget.session.seed,
    level: widget.session.level,
  );
  final _answers = <String>[];
  bool _studying = true;
  bool _finished = false;
  String? _selected;
  late final _score = _summarize();

  ExerciseScore _summarize() {
    var correct = 0;
    Detail? missed;
    for (final (index, question) in _scene.questions.indexed) {
      if (_answers[index] == _scene.answer(question.detail)) {
        correct++;
      } else {
        missed ??= question.detail;
      }
    }
    final insight = switch (missed) {
      null =>
        'Все ответы совпали с кадром. А какие детали запомнились без вопросов?',
      Detail.clock => 'Время можно запомнить как два направления: куда смотрит короткая стрелка и куда длинная.',
      Detail.birds => 'Попробуй не только сосчитать птиц, но и представить, как они расположены.',
      Detail.sign =>
        'Свяжи номер с местом: произнеси его про себя, глядя на столб.',
      Detail.train || Detail.cab || Detail.locomotive => 'Собери приметы в одну фразу: цвет поезда, его название и сторона, где находится кабина.',
      Detail.window => 'Считай окна от края кадра, а не от кабины: поезд может смотреть в любую сторону.',
      Detail.object || Detail.sticker || Detail.baggage =>
        'Раздели две приметы багажа: что на чемодане, а что рядом с ним?',
    };
    return ExerciseScore(
      correct: correct,
      total: _answers.length,
      insight: insight,
    );
  }

  void _confirm() {
    final answer = _selected;
    if (answer == null) return;
    setState(() {
      _answers.add(answer);
      _selected = null;
    });
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.session.onComplete(_score);
  }

  @override
  Widget build(BuildContext context) {
    final total = _scene.questions.length;
    final index = _answers.length;
    if (_studying) {
      return ExerciseSheet(
        session: widget.session,
        title: widget.session.track.title,
        status: 'На перроне',
        action: IssueAction(
          'Закрыть кадр',
          () => setState(() => _studying = false),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(switch (_scene.level) {
              1 => 'Рассмотри перрон. Затем закрой кадр и ответь по памяти на три вопроса.',
              2 => 'Рассмотри перрон и закрой кадр. Впереди пять вопросов. Один из них — сразу о двух деталях.',
              _ => 'Рассмотри перрон и закрой кадр. Впереди семь вопросов. Запоминай, какие детали были вместе.',
            }),
            const SizedBox(height: 16),
            _poster(),
            const SizedBox(height: 12),
            const Text('Кадр вернётся после последнего ответа.'),
          ],
        ),
      );
    }
    if (index == total) {
      return ExerciseSheet(
        session: widget.session,
        title: 'Снова на перроне',
        status: 'Разбор',
        background: InkColors.orange,
        action: IssueAction(widget.session.finishLabel, _finish),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Caption('Верно: ${_score.correct} из $total'),
            const SizedBox(height: 12),
            _poster(),
            const SizedBox(height: 16),
            for (final (i, question) in _scene.questions.indexed)
              _Evidence(
                scene: _scene,
                detail: question.detail,
                response: _answers[i],
              ),
            Divider(height: 2, thickness: 1.5, color: context.inks.text),
            const SizedBox(height: 14),
            Text(
              _score.insight,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }
    final question = _scene.questions[index];
    return ExerciseSheet(
      session: widget.session,
      title: question.detail.prompt,
      status: 'Вопрос ${index + 1}/$total',
      action: IssueAction(
        index + 1 == total ? 'Сверить с кадром' : 'Дальше',
        _selected == null ? null : _confirm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: AspectRatio(
              aspectRatio: 3.6,
              child: RepaintBoundary(
                child: CustomPaint(painter: FilmPainter(index, total)),
              ),
            ),
          ),
          const SizedBox(height: 18),
          for (final (i, value) in question.options.indexed) ...[
            if (i != 0) const SizedBox(height: 8),
            _Option(
              index: i,
              label: value,
              selected: value == _selected,
              onSelect: () {
                if (_selected == value) return;
                JournalSound.press.play();
                setState(() => _selected = value);
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _poster() => Semantics(
    container: true,
    image: true,
    label: _scene.description,
    child: _Print(StationPainter(_scene)),
  );
}

class _Print extends StatelessWidget {
  const _Print(this.painter);

  final StationPainter painter;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: painter.aspect,
    child: RepaintBoundary(child: CustomPaint(painter: painter)),
  );
}

class _Option extends StatelessWidget {
  const _Option({
    required this.index,
    required this.label,
    required this.selected,
    required this.onSelect,
  });

  final int index;
  final String label;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    inMutuallyExclusiveGroup: true,
    child: OutlinedButton(
      onPressed: onSelect,
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? context.inks.paper : context.inks.text,
        backgroundColor: selected ? context.inks.text : Colors.transparent,
        minimumSize: const Size.fromHeight(52),
        side: BorderSide(color: context.inks.text, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        textStyle: const TextStyle(
          fontFamily: 'Onest',
          fontWeight: FontWeight.w700,
          fontSize: 17,
          height: 1.2,
        ),
      ),
      child: Row(
        children: [
          if (MediaQuery.textScalerOf(context).scale(17) <= 23) ...[
            ExcludeSemantics(child: Caption('АБВГ'[index])),
            const SizedBox(width: 20),
          ],
          Expanded(child: Text(label)),
        ],
      ),
    ),
  );
}

class _Evidence extends StatelessWidget {
  const _Evidence({
    required this.scene,
    required this.detail,
    required this.response,
  });

  final StationScene scene;
  final Detail detail;
  final String response;

  @override
  Widget build(BuildContext context) {
    final answer = scene.answer(detail);
    final wide =
        detail == Detail.locomotive ||
        detail == Detail.baggage ||
        detail == Detail.window;
    final large = wide || MediaQuery.textScalerOf(context).scale(16) > 22;
    final crop = SizedBox(
      width: wide
          ? 232
          : large
          ? 124
          : 98,
      child: ExcludeSemantics(
        child: _Print(StationPainter(scene, detail: detail)),
      ),
    );
    final evidence = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Caption(detail.caption),
        const SizedBox(height: 4),
        Text(
          answer,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 19,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 3),
        Text(response == answer ? 'Верно' : 'Твой ответ: $response'),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 2, thickness: 1.5, color: context.inks.text),
        const SizedBox(height: 12),
        if (large) ...[
          crop,
          const SizedBox(height: 8),
          evidence,
        ] else
          Row(
            children: [
              crop,
              const SizedBox(width: 14),
              Expanded(child: evidence),
            ],
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}
