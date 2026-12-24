import 'package:material_ui/material_ui.dart';

import '../design/sound.dart';
import '../features/armor/armor.dart';
import '../features/armor/issue.dart';
import '../features/focus/focus.dart';
import '../features/focus/timed_focus.dart';
import '../features/logic/logic.dart';
import '../features/memory/memory.dart';
import '../features/memory/scene.dart';
import '../journal/results.dart';
import 'exercise.dart';
import 'journal_log.dart';
import 'pilot.dart';

/// One route per sitting. A day is pinned at entry even if midnight passes.
class TrainingRun extends StatefulWidget {
  const TrainingRun.daily({
    super.key,
    required this.log,
    required this.armor,
    required this.day,
  }) : practice = null;
  const TrainingRun.practice({super.key, required this.practice})
    : log = null,
      armor = null,
      day = null;

  final ({Track track, int level, int seed, MemoryPlace place})? practice;
  final JournalLog? log;
  final ArmorController? armor;
  final int? day;

  @override
  State<TrainingRun> createState() => _TrainingRunState();
}

class _TrainingRunState extends State<TrainingRun> with WidgetsBindingObserver {
  final _elapsed = Stopwatch();
  ExerciseSession? _session;
  Attempt? _practiceResult;
  bool _plane = false;
  bool _justCompleted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Time the exercise, not the daily pace selection.
    final edition = widget.log?.edition(widget.day!);
    if (edition == null || (!edition.complete && edition.attempts.isNotEmpty)) {
      _prepare();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _elapsed.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _session != null) {
      _elapsed.start();
    } else {
      _elapsed.stop();
    }
  }

  void _prepare({int? focusLevel}) {
    final practice = widget.practice;
    final log = widget.log;
    final day = widget.day;
    final track =
        practice?.track ?? Track.values[log!.edition(day!).attempts.length];
    final level = practice?.level ?? focusLevel ?? log!.levelFor(track, day!);
    final seed =
        practice?.seed ??
        (track == Track.logic ? log!.investigationSeed(day!, level) : day);
    _plane = seed == null;
    if (_plane) widget.armor!.openCover();
    final task = switch (track) {
      Track.logic when seed != null => 1 + seed % casesPerLevel(level),
      Track.memory when practice?.place == MemoryPlace.harbor => 1,
      _ => 0,
    };
    late final ExerciseSession next;
    next = ExerciseSession(
      track: track,
      seed: seed ?? day!,
      level: level,
      daily: practice == null,
      onExit: () => Navigator.pop(context),
      onComplete: (score) {
        if (_session != next) return;
        _elapsed.stop();
        final seconds = (_elapsed.elapsedMilliseconds / 1000).ceil();
        final result = Attempt(next.level, score, seconds);
        _session = null;
        if (practice != null) {
          Pilot.stage(next, task, score: score, seconds: seconds);
          setState(() => _practiceResult = result);
          return;
        }
        log!.record(day!, track, result);
        final issue = log.edition(day);
        if (identical(issue.attempts[track.index], result)) {
          Pilot.stage(next, task, score: score, seconds: seconds);
        }
        if (!issue.complete) JournalSound.turnPage();
        setState(() {
          _justCompleted =
              issue.complete && identical(issue.attempts.last, result);
          if (!issue.complete) _prepare();
        });
      },
    );
    _session = next;
    Pilot.stage(next, task);
    _elapsed
      ..reset()
      ..start();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (_practiceResult != null) {
      return PracticeResult(
        track: widget.practice!.track,
        attempt: _practiceResult!,
      );
    }
    if (session == null) {
      final log = widget.log!;
      final day = widget.day!;
      if (log.edition(day).complete) {
        return ResultsPage(log: log, day: day, justCompleted: _justCompleted);
      }
      return FocusStart(
        initial: FocusPace.values[log.levelFor(Track.focus, day) - 1],
        onExit: () => Navigator.pop(context),
        onStart: (pace) {
          if (_session == null) {
            setState(() => _prepare(focusLevel: pace.level));
          }
        },
      );
    }
    return switch (session.track) {
      Track.focus => TimedFocus(session: session),
      Track.memory => MemoryExercise(
        session: session,
        place: widget.practice?.place ?? MemoryPlace.station,
      ),
      Track.logic when _plane => ArmorIssue(
        controller: widget.armor!,
        session: session,
      ),
      Track.logic => LogicExercise(session: session),
    };
  }
}
