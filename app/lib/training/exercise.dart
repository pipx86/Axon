import 'package:flutter/foundation.dart';

enum Track {
  focus('Внимание', 'Найди подмену'),
  memory('Память', 'Свидетель'),
  logic('Логика', 'Расследование');

  const Track(this.label, this.title);

  final String label;
  final String title;
}

@immutable
class ExerciseScore {
  const ExerciseScore({
    required this.correct,
    required this.total,
    required this.insight,
    this.missedMask = 0,
  }) : assert(total > 0 && correct >= 0 && correct <= total);

  final int correct;
  final int total;
  final String insight;
  // Local question positions only, never the reader's answers.
  final int missedMask;
}

@immutable
class ExerciseSession {
  const ExerciseSession({
    required this.track,
    required this.seed,
    required this.level,
    required this.daily,
    required this.onExit,
    required this.onComplete,
    this.reviewMask,
  });

  final Track track;
  final int seed;
  final int level;
  final bool daily;
  final VoidCallback onExit;
  final ValueChanged<ExerciseScore> onComplete;

  // null: normal run; zero: replay a whole stage without changing its score.
  final int? reviewMask;

  List<T> itemsFor<T>(List<T> items) {
    final mask = reviewMask ?? 0;
    if (mask == 0) return items;
    return [
      for (final (index, item) in items.indexed)
        if (mask & (1 << index) != 0) item,
    ];
  }

  String get finishLabel => reviewMask != null
      ? 'К работе над ошибками'
      : !daily
      ? 'Завершить тренировку'
      : switch (track) {
          Track.focus => 'Дальше: память',
          Track.memory => 'Дальше: логика',
          Track.logic => 'Итоги дня',
        };
}
