import 'exercise.dart';
import 'pilot_local.dart'
    if (dart.library.js_interop) 'pilot_web.dart'
    as bridge;

// A fresh web document is required to opt in. Never replay the local journal.
abstract final class Pilot {
  static void Function()? get changeChoice => bridge.changeChoice;

  static void feature(String name) => bridge.send?.call(name, const []);

  static void stage(
    ExerciseSession session,
    int task, {
    ExerciseScore? score,
    int seconds = 0,
  }) {
    bridge.send?.call(score == null ? 'start' : 'finish', [
      session.daily ? 'day' : 'practice',
      session.track.name,
      session.level,
      task,
      if (score != null) ...[
        score.correct,
        score.total,
        seconds.clamp(0, 86400),
      ],
    ]);
  }

  static void stamp(
    ExerciseSession session,
    int motif,
    bool large,
    bool missed,
  ) {
    bridge.send?.call('target', [
      session.daily ? 'day' : 'practice',
      session.level,
      motif,
      large ? 'large' : 'small',
      missed,
    ]);
  }
}
