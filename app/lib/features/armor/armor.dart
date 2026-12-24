import 'package:flutter/foundation.dart';

import '../../progress/progress_store.dart';

enum Zone {
  wings(
    'А. Крылья',
    'Твой выбор — крылья',
    'С пробоинами в крыльях самолёты вернулись. В моторы попадали так же часто, но следов нет. Похоже, с таким повреждением не долетали до базы.',
  ),
  body(
    'Б. Корпус',
    'Твой выбор — корпус',
    'С пробоинами в корпусе самолёты долетели до базы. А машины с повреждённым мотором могли не вернуться. Лучше защитить моторы.',
  ),
  motors(
    'В. Моторы',
    'Верно! Защищаем моторы.',
    'В моторы попадали так же часто, но на схеме нет ни одной такой пробоины. Вероятно, самолёты с повреждёнными моторами не смогли вернуться.',
  );

  const Zone(this.label, this.verdict, this.explanation);

  final String label;
  final String verdict;
  final String explanation;
}

enum IssueStep { cover, choice, reveal }

enum Progress { fresh, saving, completed, readFailed, writeFailed }

@immutable
class ArmorState {
  const ArmorState(this.step, this.zone, this.progress);

  final IssueStep step;
  final Zone? zone;
  final Progress progress;
}

class ArmorController extends ValueNotifier<ArmorState> {
  ArmorController(ProgressStore store)
    : _store = store,
      super(const ArmorState(IssueStep.cover, null, Progress.fresh));

  ArmorController.review()
    : _store = null,
      super(const ArmorState(IssueStep.cover, null, Progress.fresh));

  final ProgressStore? _store;
  Zone? _firstAnswer;

  bool get firstAnswerCorrect => _firstAnswer == Zone.motors;

  void openCover({bool erase = false}) {
    _firstAnswer = null;
    value = ArmorState(
      IssueStep.cover,
      null,
      erase ? Progress.fresh : value.progress,
    );
  }

  Future<void> restore() async {
    try {
      if (await _store?.hasCompleted() ?? false) _progress(Progress.completed);
    } on Exception {
      _progress(Progress.readFailed);
    }
  }

  void _progress(Progress progress) {
    value = ArmorState(value.step, value.zone, progress);
  }

  void start() {
    value = ArmorState(IssueStep.choice, value.zone, value.progress);
  }

  void select(Zone zone) {
    if (zone != value.zone) {
      value = ArmorState(IssueStep.choice, zone, value.progress);
    }
  }

  void check() {
    if (value.step == IssueStep.choice && value.zone != null) {
      _firstAnswer ??= value.zone;
      value = ArmorState(IssueStep.reveal, value.zone, value.progress);
    }
  }

  void back() {
    if (value.step == IssueStep.cover) return;
    final step = value.step == IssueStep.reveal
        ? IssueStep.choice
        : IssueStep.cover;
    value = ArmorState(step, value.zone, value.progress);
  }

  Future<void> finish() async {
    if (value.step != IssueStep.reveal) return;
    _firstAnswer = null;
    final progress = value.progress;
    final save =
        _store != null &&
        progress != Progress.completed &&
        progress != Progress.saving;
    value = ArmorState(
      IssueStep.cover,
      null,
      save ? Progress.saving : progress,
    );
    if (!save) return;
    try {
      await _store.complete();
      _progress(Progress.completed);
    } on Exception {
      _progress(Progress.writeFailed);
    }
  }
}
