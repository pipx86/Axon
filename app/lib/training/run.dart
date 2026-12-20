import 'package:material_ui/material_ui.dart';

import '../features/armor/armor.dart';
import '../features/armor/issue.dart';
import '../features/focus/focus.dart';
import '../features/logic/logic.dart';
import '../features/memory/memory.dart';
import '../journal/results.dart';
import 'exercise.dart';
import 'journal_log.dart';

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

  final ({Track track, int level, int seed})? practice;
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _prepare();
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

  void _prepare() {
    final practice = widget.practice;
    final log = widget.log;
    final day = widget.day;
    final track =
        practice?.track ?? Track.values[log!.edition(day!).attempts.length];
    _plane = day != null && track == Track.logic && log!.firstCase(day);
    if (_plane) widget.armor!.openCover();
    late final ExerciseSession next;
    next = ExerciseSession(
      track: track,
      seed: practice?.seed ?? day!,
      level: practice?.level ?? log!.levelFor(track, day!),
      daily: practice == null,
      onExit: () => Navigator.pop(context),
      onComplete: (score) {
        if (_session != next) return;
        _elapsed.stop();
        final seconds = (_elapsed.elapsedMilliseconds / 1000).ceil();
        final result = Attempt(next.level, score, seconds);
        _session = null;
        if (practice != null) {
          setState(() => _practiceResult = result);
          return;
        }
        log!.record(day!, track, result);
        setState(() {
          if (!log.edition(day).complete) _prepare();
        });
      },
    );
    _session = next;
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
    if (session == null) return ResultsPage(log: widget.log!, day: widget.day!);
    return switch (session.track) {
      Track.focus => FocusExercise(session: session),
      Track.memory => MemoryExercise(session: session),
      Track.logic when _plane => ArmorIssue(
        controller: widget.armor!,
        session: session,
      ),
      Track.logic => LogicExercise(session: session),
    };
  }
}
