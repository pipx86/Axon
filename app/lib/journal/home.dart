import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../design/paper.dart';
import '../design/wordmark.dart';
import '../features/armor/armor.dart';
import '../training/exercise.dart';
import '../training/journal_log.dart';
import '../training/run.dart';
import 'components.dart';
import 'cover_art.dart';
import 'format.dart';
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
    super.dispose();
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) setState(_syncDate);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.log,
    builder: (context, _) {
      final log = widget.log;
      final day = dayOf(_now);
      final today = log.edition(day);
      final count = today.attempts.length;
      final streak = log.streak(day);
      final title = [
        'Смотри\nв оба',
        'Запомни\nдетали',
        'Проверь\nверсию',
        'Выпуск\nпройден',
      ][count];
      final greeting = switch (_now.hour) {
        < 6 => 'Доброй ночи',
        < 12 => 'Доброе утро',
        < 18 => 'Добрый день',
        _ => 'Добрый вечер',
      };
      void stats() =>
          _open(ProfilePage(log: log, armor: widget.armor, day: day));
      void start() {
        if (today.complete) {
          _open(ResultsPage(log: log, day: day));
        } else {
          _open(TrainingRun.daily(log: log, armor: widget.armor, day: day));
        }
      }

      return Paper(
        background: InkColors.blue,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final width = bounds.maxWidth;
            final compact = bounds.maxHeight < 745;
            final inset = width * .054;
            final heroHeight = (bounds.maxHeight - (compact ? 518 : 572)).clamp(
              width * .45,
              width * .76,
            );
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(inset, 8, inset, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Wordmark(width: width * .28),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Semantics(
                                button: true,
                                label: 'Мой прогресс',
                                child: InkWell(
                                  onTap: stats,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight: 48,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.local_fire_department,
                                          color: InkColors.orange,
                                          size: 21,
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
                                        const SizedBox(width: 14),
                                        const Icon(
                                          Icons.equalizer,
                                          color: InkColors.cream,
                                          size: 25,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(
                          color: InkColors.cream,
                          height: 2,
                          thickness: 1.5,
                        ),
                        SizedBox(height: compact ? 10 : 14),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 10,
                          runSpacing: 4,
                          children: [
                            Caption(greeting),
                            Caption(
                              '${weekdays[_now.weekday - 1]}, ${calendarDate(_now)}',
                            ),
                          ],
                        ),
                        SizedBox(height: compact ? 10 : 14),
                        Headline(title, width * (compact ? .127 : .145)),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: heroHeight,
                    child: Lookout(progress: count),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      inset,
                      6,
                      inset,
                      compact ? 15 : 21,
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
                  ColoredBox(
                    color: InkColors.cream,
                    child: DefaultTextStyle.merge(
                      style: const TextStyle(color: InkColors.ink),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (bounds.maxHeight - heroHeight - 293)
                              .clamp(0, double.infinity),
                        ),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(inset, 18, inset, 20),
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
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  const Caption('Выпуск дня'),
                                  Caption(
                                    '$count из 3  ·  ${today.complete ? clock(today.seconds) : '≈ 5 мин'}',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                spacing: 4,
                                children: [
                                  for (final track in Track.values)
                                    Expanded(
                                      child: ColoredBox(
                                        color: track.index < count
                                            ? InkColors.blue
                                            : track.index == count
                                            ? InkColors.orange
                                            : const Color(0xFFD8D1BD),
                                        child: const SizedBox(height: 5),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              for (final track in Track.values)
                                TrackLine(
                                  track: track,
                                  done: track.index < count,
                                  label:
                                      track == Track.logic && log.firstCase(day)
                                      ? 'Броня'
                                      : track.title,
                                  onTap: track.index == count
                                      ? start
                                      : () => _open(
                                          PracticePage(
                                            log: log,
                                            day: day,
                                            armor: widget.armor,
                                            initial: track,
                                          ),
                                        ),
                                ),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextButton.icon(
                                      onPressed: () => _open(
                                        PracticePage(
                                          log: log,
                                          day: day,
                                          armor: widget.armor,
                                          initial: Track.focus,
                                        ),
                                      ),
                                      style: TextButton.styleFrom(
                                        foregroundColor: InkColors.blue,
                                        alignment: Alignment.centerLeft,
                                        padding: EdgeInsets.zero,
                                      ),
                                      icon: const Icon(
                                        Icons.auto_stories_outlined,
                                        size: 19,
                                      ),
                                      label: const Text(
                                        'Свободный режим',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: stats,
                                    style: TextButton.styleFrom(
                                      foregroundColor: InkColors.blue,
                                      padding: EdgeInsets.zero,
                                    ),
                                    child: const Text(
                                      'Прогресс',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    },
  );
}
