import 'package:material_ui/material_ui.dart';

import '../../design/exercise_sheet.dart';
import '../../design/journal.dart';
import '../../design/palette.dart';
import '../../design/sound.dart';
import '../../training/exercise.dart';
import 'artwork.dart';
import 'harbor.dart';
import 'scene.dart';

class MemoryExercise extends StatelessWidget {
  const MemoryExercise({
    super.key,
    required this.session,
    this.place = MemoryPlace.station,
  });

  final ExerciseSession session;
  final MemoryPlace place;

  @override
  Widget build(BuildContext context) => switch (place) {
    MemoryPlace.station => _Witness<Detail, StationScene>(
      session,
      place,
      StationScene.new,
      StationPainter.new,
    ),
    MemoryPlace.harbor => _Witness<HarborDetail, HarborScene>(
      session,
      place,
      HarborScene.new,
      HarborPainter.new,
    ),
  };
}

class _Witness<D extends SceneDetail, S extends MemoryScene<D>>
    extends StatefulWidget {
  const _Witness(this.session, this.place, this.create, this.paint);

  final ExerciseSession session;
  final MemoryPlace place;
  final S Function({required int seed, required int level}) create;
  final ScenePainter Function(S scene, {D? detail}) paint;

  @override
  State<_Witness<D, S>> createState() => _WitnessState<D, S>();
}

class _WitnessState<D extends SceneDetail, S extends MemoryScene<D>>
    extends State<_Witness<D, S>> {
  late final S _scene = widget.create(
    seed: widget.session.seed,
    level: widget.session.level,
  );

  ScenePainter _paint(D? detail) => widget.paint(_scene, detail: detail);

  late final _questions = widget.session.itemsFor(_scene.questions);
  final _answers = <String>[];
  bool _studying = true;
  bool _finished = false;
  String? _selected;
  late final _score = _summarize();

  ExerciseScore _summarize() {
    var correct = 0;
    D? missed;
    var missedMask = 0;
    for (final (index, question) in _questions.indexed) {
      if (_answers[index] == _scene.answer(question.detail)) {
        correct++;
      } else {
        missed ??= question.detail;
        if (widget.session.daily) missedMask |= 1 << index;
      }
    }
    return ExerciseScore(
      correct: correct,
      total: _answers.length,
      missedMask: missedMask,
      insight: missed?.tip ?? 'Все ответы совпали с кадром. А какие детали запомнились без вопросов?',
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
    final total = _questions.length;
    final index = _answers.length;
    if (_studying) {
      return ExerciseSheet(
        session: widget.session,
        title: widget.session.track.title,
        status: widget.place.location,
        action: IssueAction(
          'Закрыть кадр',
          () => setState(() => _studying = false),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.session.reviewMask != null)
              Text('Рассмотри перрон ещё раз и закрой кадр. Вопросов: $total.')
            else
              Text(switch (widget.session.level) {
                1 =>
                  'Рассмотри ${widget.place.label.toLowerCase()}. Затем закрой кадр и ответь по памяти на три вопроса.',
                2 =>
                  'Рассмотри ${widget.place.label.toLowerCase()} и закрой кадр. Впереди пять вопросов. Один из них — сразу о двух деталях.',
                _ =>
                  'Рассмотри ${widget.place.label.toLowerCase()} и закрой кадр. Впереди семь вопросов. Запоминай, какие детали были вместе.',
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
        title: 'Снова ${widget.place.location}',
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
            for (final (i, question) in _questions.indexed)
              _Evidence(
                detail: question.detail,
                painter: _paint(question.detail),
                answer: _scene.answer(question.detail),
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
    final question = _questions[index];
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
                JournalSound.answer();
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
    child: _Print(_paint(null)),
  );
}

class _Print extends StatelessWidget {
  const _Print(this.painter);

  final ScenePainter painter;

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
    required this.detail,
    required this.painter,
    required this.answer,
    required this.response,
  });

  final SceneDetail detail;
  final ScenePainter painter;
  final String answer;
  final String response;

  @override
  Widget build(BuildContext context) {
    final wide =
        painter.aspect > 2.4 ||
        detail == HarborDetail.ring ||
        detail == HarborDetail.flag ||
        detail == HarborDetail.cargo;
    final large = wide || MediaQuery.textScalerOf(context).scale(16) > 22;
    final crop = SizedBox(
      width: wide
          ? 232
          : large
          ? 124
          : 98,
      child: ExcludeSemantics(child: _Print(painter)),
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
