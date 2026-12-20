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
  }) : assert(total > 0 && correct >= 0 && correct <= total);

  final int correct;
  final int total;
  final String insight;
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
  });

  final Track track;
  final int seed;
  final int level;
  final bool daily;
  final VoidCallback onExit;
  final ValueChanged<ExerciseScore> onComplete;

  String get finishLabel => !daily
      ? 'Завершить тренировку'
      : switch (track) {
          Track.focus => 'Дальше: память',
          Track.memory => 'Дальше: логика',
          Track.logic => 'Итоги дня',
        };
}
