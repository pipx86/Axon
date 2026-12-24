import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/motion.dart';
import '../design/palette.dart';
import '../design/paper.dart';
import '../design/sound.dart';
import '../design/wordmark.dart';
import '../features/armor/armor.dart';
import '../features/focus/stamp_art.dart';
import '../training/exercise.dart';
import '../training/journal_log.dart';
import '../training/pilot.dart';
import '../training/run.dart';
import 'about.dart';
import 'collection.dart';
import 'components.dart';
import 'controls.dart';
import 'eye.dart';
import 'cover_art.dart';
import 'format.dart';
import 'navigation.dart';
import 'practice.dart';
import 'profile.dart';
import 'results.dart';

class JournalHome extends StatefulWidget {
  const JournalHome({super.key, required this.log, required this.armor});
  final JournalLog log;
  final ArmorController armor;

  @override
  State<JournalHome> createState() => _JournalHomeState();
}

class _JournalHomeState extends State<JournalHome> with WidgetsBindingObserver {
  late DateTime _now;
  Timer? _boundary;
  JournalSection _section = JournalSection.today;
  final _scroll = {JournalSection.today: ScrollController()};
  final _pointer = ValueNotifier<Offset?>(null);
  Timer? _release;

  void _follow(PointerEvent event) {
    _release?.cancel();
    _pointer.value = event.position;
  }

  void _letGo(PointerUpEvent event) {
    if (event.kind == PointerDeviceKind.mouse) return;
    // Keep even a quick tap visible before the pupil glides home.
    _release?.cancel();
    _release = Timer(
      const Duration(milliseconds: 520),
      () => _pointer.value = null,
    );
  }

  Widget _watch(Widget cover) {
    if (MediaQuery.disableAnimationsOf(context)) return cover;
    return MouseRegion(
      onExit: (_) => _pointer.value = null,
      onHover: (event) {
        // Flutter Web maps pointerleave after touch-up to a final hover.
        if (event.kind != PointerDeviceKind.touch) _follow(event);
      },
      child: Listener(
        onPointerDown: _follow,
        onPointerMove: _follow,
        onPointerUp: _letGo,
        onPointerCancel: (_) => _pointer.value = null,
        child: cover,
      ),
    );
  }

  void _select(JournalSection section) {
    if (section == _section) {
      final controller = _scroll[section]!;
      if (!controller.hasClients || controller.offset == 0) return;
      if (mobileWeb || MediaQuery.disableAnimationsOf(context)) {
        controller.jumpTo(0);
      } else {
        controller.animateTo(
          0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
      return;
    }
    if (section == JournalSection.today) {
      Navigator.pop(context);
      return;
    }
    Pilot.feature(section.name);
    if (_section == JournalSection.today) {
      // One Back to the cover, no matter how many sections were visited.
      ModalRoute.of(context)!.addLocalHistoryEntry(
        LocalHistoryEntry(
          onRemove: () => setState(() => _section = JournalSection.today),
        ),
      );
    }
    setState(() {
      _scroll.putIfAbsent(section, ScrollController.new);
      _section = section;
    });
  }

  Future<void> _about() async {
    final cleared = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AboutAxon(log: widget.log, armor: widget.armor),
      ),
    );
    if (!mounted || cleared != true) return;
    returnToJournal(context);
    setState(() {
      for (final controller in _scroll.values) {
        controller.dispose();
      }
      _scroll
        ..clear()
        ..[JournalSection.today] = ScrollController();
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncDate();
  }

  void _syncDate() {
    _now = DateTime.now();
    _boundary?.cancel();
    final tomorrow = DateTime(_now.year, _now.month, _now.day + 1);
    _boundary = Timer(tomorrow.difference(_now), () => setState(_syncDate));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(_syncDate);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _boundary?.cancel();
    _release?.cancel();
    _pointer.dispose();
    for (final controller in _scroll.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) setState(_syncDate);
  }

  @override
  Widget build(BuildContext context) {
    final day = dayOf(_now);
    final log = widget.log;
    return Paper(
      background: _section == JournalSection.today
          ? InkColors.blue
          : InkColors.cream,
      footer: JournalTabs(current: _section, onSelect: _select),
      child: IndexedStack(
        index: _section.index,
        sizing: StackFit.expand,
        children: [
          for (final section in JournalSection.values)
            if (_scroll[section] case final controller?)
              TickerMode(
                enabled: _section == section,
                child: PrimaryScrollController(
                  controller: controller,
                  child: switch (section) {
                    JournalSection.today => ListenableBuilder(
                      listenable: log,
                      builder: (context, _) => _cover(context, day),
                    ),
                    JournalSection.practice => PracticePage(
                      key: ValueKey(day),
                      armor: widget.armor,
                      log: log,
                      day: day,
                    ),
                    JournalSection.album => ListenableBuilder(
                      listenable: log,
                      builder: (context, _) {
                        final history = log.completedThrough(day);
                        return StampAlbum(
                          key: ValueKey(history.firstOrNull?.day),
                          history: history,
                        );
                      },
                    ),
                    JournalSection.progress => ProfilePage(
                      log: log,
                      day: day,
                      onAlbum: () => _select(JournalSection.album),
                      onAbout: _about,
                    ),
                  },
                ),
              )
            else
              const SizedBox.shrink(),
        ],
      ),
    );
  }

  Widget _cover(BuildContext context, int day) {
    final log = widget.log;
    final today = log.edition(day);
    final count = today.attempts.length;
    final mark = today.complete
        ? latestKeepsake(log.completedThrough(day))
        : null;
    final streak = log.streak(day);
    final firstCase = log.firstCase(day);
    final title = [
      'Смотри\nв оба',
      'Запомни\nдетали',
      'Проверь\nверсию',
      'До\nзавтра!',
    ][count];
    final greeting = switch (_now.hour) {
      < 6 => 'Доброй ночи',
      < 12 => 'Доброе утро',
      < 18 => 'Добрый день',
      _ => 'Добрый вечер',
    };
    void stats() => _select(JournalSection.progress);
    void start() {
      if (today.complete) {
        Pilot.feature('history');
        _open(ResultsPage(log: log, day: day));
      } else {
        JournalSound.turnPage();
        _open(TrainingRun.daily(log: log, armor: widget.armor, day: day));
      }
    }

    return _watch(
      LayoutBuilder(
        builder: (context, bounds) {
          final width = bounds.maxWidth;
          final compact = bounds.maxHeight < 745;
          final inset = width * .054;
          final height = (bounds.maxHeight - (compact ? 501 : 575)).clamp(
            width * .50,
            width * .66,
          );
          final large = MediaQuery.textScalerOf(context).scale(16) > 19;
          return ColoredBox(
            color: context.inks.paper,
            child: SingleChildScrollView(
              primary: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Material(
                    color: context.inks.cover,
                    animationDuration: Duration.zero,
                    textStyle: DefaultTextStyle.of(context).style
                        .copyWith(color: InkColors.cream),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(inset, 7, inset, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Header(
                                width: width,
                                pointer: _pointer,
                                streak: streak,
                                stats: stats,
                              ),
                              const Divider(
                                color: InkColors.cream,
                                height: 2,
                                thickness: 1.5,
                              ),
                              SizedBox(height: compact ? 8 : 13),
                              if (large)
                                Caption(
                                  '${weekdays[_now.weekday - 1]}, ${calendarDate(_now)}',
                                ),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Caption(
                                          mark == null
                                              ? greeting
                                              : 'Марка дня / ${mark.stamp.motif.title}',
                                        ),
                                        SizedBox(height: compact ? 6 : 9),
                                        Headline(
                                          large && today.complete
                                              ? 'До завтра!'
                                              : title,
                                          width *
                                              (large && today.complete
                                                  ? .09
                                                  : compact
                                                  ? .13
                                                  : .145),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (!large)
                                    Dateline(date: _now, width: width * .245),
                                ],
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: mark == null
                              ? height
                              : large
                              ? width * .32
                              : height * .86,
                          child: IssuePrints(
                            progress: count,
                            earned: mark == null
                                ? null
                                : StampArt(mark.stamp, mark.slot + 1),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: inset),
                          child: Text(
                            switch (count) {
                              0 => 'На листе подменили одну марку. Какую?',
                              1 => 'Один взгляд на перрон. Что запомнишь?',
                              2 when firstCase =>
                                'Пробоин много. А где нужна броня?',
                              2 => 'Три версии. Какая выдержит проверку?',
                              _ => today.attempts.last.score.insight,
                            },
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            inset,
                            12,
                            inset,
                            compact ? 15 : 19,
                          ),
                          child: IssueAction(
                            today.complete
                                ? 'Посмотреть итоги'
                                : count == 0
                                ? 'Начать занятие'
                                : 'Продолжить занятие',
                            start,
                            light: true,
                          ),
                        ),
                        const Perforation(),
                      ],
                    ),
                  ),
                  Material(
                    color: context.inks.paper,
                    animationDuration: Duration.zero,
                    textStyle: DefaultTextStyle.of(context).style
                        .copyWith(color: context.inks.text),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(inset, 13, inset, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (log.readFailed || log.writeFailed)
                            SaveNotice(
                              readError: log.readFailed,
                              onRetry: log.retry,
                            ),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            children: [
                              const Headline('В номере', 22),
                              Caption(
                                '$count из 3  /  ${today.complete ? clock(today.seconds) : '≈ 5 мин'}',
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Divider(
                            height: 2,
                            thickness: 2,
                            color: context.inks.text,
                          ),
                          for (final track in Track.values)
                            TrackLine(
                              track: track,
                              label: track == Track.logic && firstCase
                                  ? 'Куда поставить броню?'
                                  : track.title,
                              score: track.index < count
                                  ? today.attempts[track.index].score
                                  : null,
                              onTap: track.index == count ? start : null,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.width,
    required this.pointer,
    required this.streak,
    required this.stats,
  });
  final double width;
  final ValueNotifier<Offset?> pointer;
  final int streak;
  final VoidCallback stats;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Wordmark(
        width: width * .28,
        gaze: pointer,
        onEye: () {
          Pilot.feature('eye');
          openEye(context);
        },
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const JournalControls(),
            Flexible(
              child: Semantics(
                label: 'Мой прогресс',
                child: TextButton(
                  onPressed: stats,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                    foregroundColor: InkColors.cream,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_fire_department,
                        color: InkColors.orange,
                        size: 20,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          pluralDays(streak),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      const Icon(
                        Icons.equalizer,
                        color: InkColors.cream,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
