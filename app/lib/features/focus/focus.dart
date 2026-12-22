import 'package:material_ui/material_ui.dart';

import '../../design/exercise_sheet.dart';
import '../../design/journal.dart';
import '../../design/palette.dart';
import '../../design/sound.dart';
import '../../training/exercise.dart';
import 'album.dart';
import 'stamp_art.dart';

class FocusExercise extends StatefulWidget {
  const FocusExercise({super.key, required this.session});

  final ExerciseSession session;

  @override
  State<FocusExercise> createState() => _FocusExerciseState();
}

enum _View { study, copy, compare, review, finished }

class _FocusExerciseState extends State<FocusExercise> {
  late final _album = generateAlbum(
    seed: widget.session.seed,
    level: widget.session.level,
  );
  int _index = 0;
  int _correct = 0;
  _View _view = _View.study;
  late int _choice;

  AlbumRound get _round => _album[_index];
  bool get _last => _index == _album.length - 1;

  void _answer(int choice) {
    if (_view != _View.copy) return;
    JournalSound.press.play();
    setState(() {
      _choice = choice;
      if (choice == _round.target) _correct++;
      _view = _View.review;
    });
  }

  void _advance(_View from) {
    // Two taps can arrive before the first one has rebuilt the sheet.
    if (_view != from) return;
    switch (from) {
      case _View.study:
      case _View.compare:
        setState(() => _view = _View.copy);
      case _View.copy:
        setState(() => _view = _View.compare);
      case _View.review:
        if (_last) {
          setState(() => _view = _View.finished);
          widget.session.onComplete(
            ExerciseScore(
              correct: _correct,
              total: _album.length,
              insight: _correct == _album.length
                  ? 'Все подмены найдены с первого раза: изменилась лишь одна деталь на каждом листе.'
                  : 'Сверяй марки по рядам: сначала силуэт, потом число и форму деталей.',
            ),
          );
        } else {
          setState(() {
            _index++;
            _view = _View.study;
          });
        }
      case _View.finished:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = _view;
    final review = view == _View.review || view == _View.finished;
    final label = switch (view) {
      _View.study => 'Показать копию',
      _View.copy => 'Сверить с оригиналом',
      _View.compare => 'Вернуться к копии',
      _View.review ||
      _View.finished => _last ? widget.session.finishLabel : 'Следующий лист',
    };
    return ExerciseSheet(
      key: ValueKey((_index, review)),
      session: widget.session,
      status: 'Лист ${_index + 1} / ${_album.length}',
      title: !review
          ? 'Найди подмену'
          : _choice == _round.target
          ? 'Верно!'
          : 'Подмена здесь',
      background: review ? InkColors.orange : InkColors.cream,
      action: IssueAction(
        label,
        view == _View.finished ? null : () => _advance(view),
      ),
      child: review
          ? _Review(
              round: _round,
              choice: _choice,
              result: _last
                  ? 'С первого раза: $_correct из ${_album.length}'
                  : null,
            )
          : _SheetOfStamps(round: _round, view: view, onAnswer: _answer),
    );
  }
}

class _SheetOfStamps extends StatelessWidget {
  const _SheetOfStamps({
    required this.round,
    required this.view,
    required this.onAnswer,
  });

  final AlbumRound round;
  final _View view;
  final ValueChanged<int> onAnswer;

  @override
  Widget build(BuildContext context) {
    final copy = view == _View.copy;
    final count = round.original.length;
    final columns = count == 4 ? 2 : 3;
    // Keep both prints registered, even when instructions wrap. Only the
    // first swap fades the entire sheet in, not just the changed drawing.
    final fade = copy && !MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Рассмотри марки. На копии нажми на ту, где изменилась деталь.',
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Flexible(
              child: Semantics(
                liveRegion: true,
                child: Caption(copy ? 'Копия' : 'Оригинал'),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Divider(color: InkColors.ink, thickness: 1.5),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TweenAnimationBuilder<double>(
          key: ValueKey(view == _View.study),
          tween: Tween(begin: fade ? 0 : 1, end: 1),
          duration: fade ? const Duration(milliseconds: 220) : Duration.zero,
          curve: Curves.easeIn,
          builder: (_, opacity, child) =>
              Opacity(opacity: opacity, child: child),
          child: RepaintBoundary(
            child: Column(
              children: [
                for (var start = 0; start < count; start += columns)
                  Row(
                    children: [
                      for (var i = start; i < start + columns; i++)
                        Expanded(
                          child: StampTile(
                            index: i,
                            stamp: copy ? round.copyAt(i) : round.original[i],
                            onPressed: copy ? () => onAnswer(i) : null,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class StampTile extends StatelessWidget {
  const StampTile({
    super.key,
    required this.index,
    required this.stamp,
    this.onPressed,
  });

  final int index;
  final Stamp stamp;
  final VoidCallback? onPressed;

  static final _style =
      TextButton.styleFrom(
        padding: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(),
        foregroundColor: InkColors.blue,
      ).copyWith(
        side: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? const BorderSide(color: InkColors.blue, width: 2)
              : BorderSide.none,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final art = CustomPaint(painter: StampArt(stamp, index + 1));
    return Semantics(
      key: ValueKey(onPressed != null),
      container: true,
      excludeSemantics: true,
      image: onPressed == null,
      button: onPressed != null,
      onTap: onPressed,
      label: 'Марка ${index + 1}. ${stamp.description}',
      child: AspectRatio(
        aspectRatio: 1,
        child: onPressed == null
            ? art
            : TextButton(
                style: _style,
                onPressed: onPressed,
                child: SizedBox.expand(child: art),
              ),
      ),
    );
  }
}

class _Review extends StatelessWidget {
  const _Review({
    required this.round,
    required this.choice,
    required this.result,
  });

  final AlbumRound round;
  final int choice;
  final String? result;

  @override
  Widget build(BuildContext context) {
    final before = round.original[round.target];
    final chosen = round.original[choice].motif.title;
    Widget example(String label, Stamp stamp) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Caption(label),
          const SizedBox(height: 6),
          AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(painter: StampArt(stamp, round.target + 1)),
          ),
          const SizedBox(height: 8),
          Text(
            round.difference(stamp),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (choice != round.target) ...[
          Text('Твой выбор — «$chosen». На этой марке всё как в оригинале.'),
          const SizedBox(height: 16),
        ],
        Text(
          'Марка № ${round.target + 1} · ${before.motif.title}',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 21,
            height: 1.15,
          ),
        ),
        const Divider(height: 24, thickness: 1.5, color: InkColors.ink),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            example('Было', before),
            example('Стало', round.replacement),
          ],
        ),
        if (result != null) ...[
          const Divider(height: 32, thickness: 1.5, color: InkColors.ink),
          Caption(result!),
        ],
      ],
    );
  }
}
