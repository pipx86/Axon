import 'package:axon/app.dart';
import 'package:axon/design/palette.dart';
import 'package:axon/design/paper.dart';
import 'package:axon/design/preferences.dart';
import 'package:axon/design/wordmark.dart';
import 'package:axon/features/armor/armor.dart';
import 'package:axon/features/focus/album.dart';
import 'package:axon/features/focus/focus.dart';
import 'package:axon/features/memory/scene.dart';
import 'package:axon/journal/about.dart';
import 'package:axon/journal/collection.dart';
import 'package:axon/journal/cover_art.dart';
import 'package:axon/journal/practice.dart';
import 'package:axon/journal/results.dart';
import 'package:axon/progress/progress_store.dart';
import 'package:axon/training/exercise.dart';
import 'package:axon/training/journal_log.dart';
import 'package:axon/training/run.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Local implements JournalStore, ProgressStore {
  String? saved;
  String? misses;

  @override
  Future<String?> readMisses() async => misses;

  @override
  Future<void> writeMisses(String data) async => misses = data;
  bool offline = false;
  bool completed = false;

  @override
  Future<void> eraseLog() async {
    saved = null;
    misses = null;
    completed = false;
  }

  @override
  Future<String?> readLog() async => saved;
  @override
  Future<void> writeLog(String data) async {
    if (offline) throw Exception('Storage offline');
    saved = data;
  }

  @override
  Future<bool> hasCompleted() async => completed;
  @override
  Future<void> complete() async {
    completed = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (family, files) in [
      ('Oswald', ['Oswald-700']),
      ('Onest', ['Onest-400', 'Onest-700']),
      ('IBM Plex Mono', ['IBMPlexMono-Bold']),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        loader.addFont(rootBundle.load('assets/fonts/$file.ttf'));
      }
      await loader.load();
    }
  });

  Future<void> press(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 664);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
  }

  testWidgets(
    'Only missed items return after reload; review cannot overwrite the day or archive',
    (tester) async {
      phone(tester);
      final disk = _Local();
      final original = JournalLog(disk);
      const day = 20000;
      for (final track in Track.values) {
        final logic = track == Track.logic;
        original.record(
          day,
          track,
          Attempt(
            track == Track.focus ? 3 : 1,
            ExerciseScore(
              correct: logic ? 0 : 2,
              total: logic ? 1 : 3,
              missedMask: logic ? 0 : 2,
              insight: logic
                  ? 'Когда видишь только успешные примеры, спроси: кто не попал в выборку?'
                  : 'Вывод',
            ),
            10,
          ),
        );
      }
      await original.saved;
      final snapshot = (disk.saved, disk.misses);
      final log = JournalLog(disk);
      await log.restore();
      await tester.pumpWidget(
        MaterialApp(
          home: ResultsPage(log: log, day: day),
        ),
      );
      Future<void> click(String text) => press(tester, find.text(text));
      await click('Работа над ошибками');
      await click('Повторить: внимание');
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      final round = generateTimedAlbum(day)[1];
      await press(
        tester,
        find.bySemanticsLabel(
          'Марка ${round.target + 1}. ${round.replacement.description}',
        ),
      );
      await click('К работе над ошибками');
      expect(find.text('На повторе: 1/1'), findsOneWidget);
      await click('Повторить: память');
      await click('Закрыть кадр');
      final station = StationScene(seed: day, level: 1);
      final detail = station.questions[1].detail;
      await click(station.answer(detail));
      await click('Сверить с кадром');
      await click('К работе над ошибками');
      await click('Повторить: логика');
      await click('Начать расследование');
      await click('В. Моторы');
      await click('Проверить версию');
      await click('К работе над ошибками');
      expect(find.text('На повторе: 1/1'), findsNWidgets(3));
      await log.saved;
      expect((disk.saved, disk.misses), snapshot);
      expect(disk.completed, isFalse);
      expect(log.edition(day).correct, 4);
      await tester.pumpWidget(const SizedBox.shrink());
      await log.clear();
      expect(disk.misses, isNull);
    },
  );

  testWidgets(
    'A reload between exercises keeps earlier results and scores only the initial hypothesis',
    (tester) async {
      phone(tester);
      const day = 20000;
      final storage = _Local();
      var log = JournalLog(storage);
      final armor = ArmorController(storage);
      Future<void> enter() async {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: TrainingRun.daily(day: day, log: log, armor: armor),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> click(String text) =>
          press(tester, find.text(text, skipOffstage: false));
      await enter();
      final album = generateTimedAlbum(day);
      await click('Сложный');
      expect(log.edition(day).attempts, isEmpty);
      await tester.tap(find.text('Начать'));
      await tester.pump();
      for (final (index, round) in album.indexed) {
        await tester.pump(const Duration(milliseconds: 2990));
        expect(find.text('ЗАПОМНИ МАРКИ'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 820));
        expect(
          tester
              .widgetList<StampTile>(find.byType(StampTile))
              .where((tile) => tile.onPressed != null),
          hasLength(4),
        );
        await press(
          tester,
          find.bySemanticsLabel(
            'Марка ${round.target + 1}. ${round.replacement.description}',
          ),
        );
        if (index == 2) {
          await click('Дальше: память');
        } else {
          await tester.tap(
            find.text(index == 0 ? 'Второй раунд' : 'Третий раунд'),
          );
          await tester.pump();
        }
      }
      await log.saved;
      expect(log.edition(day).correct, 3);
      expect(log.edition(day).attempts.single.level, 3);
      await click('Закрыть кадр');
      log = JournalLog(storage);
      await log.restore();
      await enter();
      expect(log.edition(day).attempts.single.level, 3);
      await click('Закрыть кадр');
      final station = StationScene(seed: day, level: 1);
      for (final item in station.questions) {
        await click(station.answer(item.detail));
        await click(
          item == station.questions.last ? 'Сверить с кадром' : 'Дальше',
        );
      }
      await click('Дальше: логика');
      await click('Начать расследование');
      await click('А. Крылья');
      await click('Проверить версию');
      await press(tester, find.byTooltip('К выбору'));
      await click('В. Моторы');
      await click('Проверить версию');
      await tester.ensureVisible(find.text('Итоги дня'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Итоги дня'));
      await tester.pump();
      expect(find.text('НОВАЯ МАРКА'), findsOneWidget);
      expect(find.byType(Dateline), findsNothing);
      await tester.pumpAndSettle();
      expect(tester.widget<Dateline>(find.byType(Dateline)).date, dateOf(day));
      await log.saved;
      expect(find.text('6/7'), findsOneWidget);
      expect(find.text('86%'), findsOneWidget);
      expect(log.edition(day).attempts.last.score.correct, 0);
      final insight = log.edition(day).attempts.last.score.insight;
      expect(find.text(insight), findsOneWidget);
      expect(find.text('Логика'), findsNothing);
      await click('По этапам');
      expect(find.text('Логика'), findsOneWidget);
      expect(find.text('0/1'), findsOneWidget);
      expect(find.text('УР. 3'), findsOneWidget);
      await click('По этапам');
      expect(find.text('Логика'), findsNothing);
      expect(find.text(insight), findsOneWidget);
      await click('Открыть альбом');
      expect(find.text('ВСЕГО: 1'), findsOneWidget);
      await press(tester, find.bySemanticsLabel(RegExp(r'^Марка 1\.')));
      expect(
        find.text(log.edition(day).attempts.last.score.insight),
        findsOneWidget,
      );
      await click('К альбому');
      await press(tester, find.byTooltip('Назад'));
      await click('Открыть альбом');
      expect(find.text('ВСЕГО: 1'), findsOneWidget);
      expect(log.streak(day), 1);
      expect(storage.completed, isTrue);
      final restored = JournalLog(storage);
      await restored.restore();
      expect(restored.edition(day).complete, isTrue);
      expect(restored.edition(day + 1).attempts, isEmpty);
      expect(restored.firstCase(day + 1), isFalse);
      await enter();
      expect(find.text('НОВАЯ МАРКА'), findsNothing);
      expect(find.text('МАРКА ВЫПУСКА'), findsOneWidget);
      expect(find.byType(Dateline), findsOneWidget);
    },
  );

  Future<void> openFeedback(WidgetTester tester) async {
    final button = find.text('Подготовить отзыв');
    await tester.scrollUntilVisible(button, 300);
    await press(tester, button);
  }

  testWidgets(
    'A fresh launch lifts the logo away once and a tap can skip it without starting a lesson',
    (tester) async {
      phone(tester);
      final disk = _Local();
      final log = JournalLog(disk);
      Future<void> launch() => tester.pumpWidget(
        AxonApp(key: UniqueKey(), log: log, armor: ArmorController(disk)),
      );
      final intro = find.byWidgetPredicate(
        (w) => w is Wordmark && w.intro != null,
      );
      await launch();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      final initial = tester.getCenter(intro).dy;
      await tester.pump(const Duration(milliseconds: 700));
      expect(tester.getCenter(intro).dy, lessThan(initial));
      await tester.pumpAndSettle();
      expect(intro, findsNothing);
      await press(tester, find.text('Практика'));
      await press(tester, find.text('Сегодня'));
      expect(intro, findsNothing);
      await launch();
      await tester.tapAt(tester.getCenter(find.text('Начать занятие')));
      await tester.pump();
      expect(intro, findsNothing);
      expect(find.byType(TrainingRun), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'The fourth tap opens a still, interactive print with reduced motion and no score',
    (tester) async {
      phone(tester);
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final disk = _Local();
      final log = JournalLog(disk);
      await tester.pumpWidget(AxonApp(log: log, armor: ArmorController(disk)));
      final logo = tester.getRect(find.byType(Wordmark));
      await tester.tapAt(logo.centerLeft + const Offset(10, 0));
      await tester.pumpAndSettle();
      final close = find.byTooltip('Закрыть выпуск');
      expect(close, findsNothing);
      final eye = logo.topLeft + Offset(logo.width * 77 / 121, logo.height / 2);
      await tester.dragFrom(eye, const Offset(0, 100));
      await tester.pumpAndSettle();
      for (final mood in ['Удивлён', 'Прищурился', 'Сердится']) {
        await tester.tapAt(eye);
        await tester.pumpAndSettle();
        expect(close, findsNothing);
        expect(
          tester
              .getSemantics(find.bySemanticsLabel(RegExp('Глаз в логотипе')))
              .value,
          mood,
        );
      }
      await tester.tapAt(eye);
      await tester.pumpAndSettle();
      expect(close, findsOneWidget);
      expect(find.text('Сузить зрачок'), findsOneWidget);
      await press(tester, find.bySemanticsLabel('Гравюра с глазом'));
      expect(find.text('Вернуть круглый зрачок'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('Вернуть круглый зрачок'), findsOneWidget);
      await press(tester, find.text('Вернуть круглый зрачок'));
      expect(find.text('Сузить зрачок'), findsOneWidget);
      await press(tester, find.byTooltip('Закрыть выпуск'));
      expect(find.text('Начать занятие'), findsOneWidget);
      expect(log.edition(dayOf(DateTime.now())).attempts, isEmpty);
      await press(tester, find.text('Альбом'));
      expect(find.text('ВСЕГО: 0'), findsOneWidget);
      expect(disk.saved, isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'The eye calms down on a pause or tab change and a burst only opens one print',
    (tester) async {
      phone(tester);
      final disk = _Local();
      await tester.pumpWidget(
        AxonApp(log: JournalLog(disk), armor: ArmorController(disk)),
      );
      await tester.pumpAndSettle();
      final eye = tester.getCenter(
        find.bySemanticsLabel(RegExp('Глаз в логотипе')),
      );
      final close = find.byTooltip('Закрыть выпуск');
      Future<void> poke(int n) async {
        for (var i = 0; i < n; i++) {
          await tester.tapAt(eye);
          await tester.pump(const Duration(milliseconds: 90));
        }
      }

      await poke(3);
      await tester.pump(const Duration(seconds: 5));
      await poke(2);
      expect(close, findsNothing);
      await press(tester, find.text('Практика'));
      await press(tester, find.text('Сегодня'));
      await poke(3);
      expect(close, findsNothing);
      await poke(3);
      await tester.pumpAndSettle();
      expect(close, findsOneWidget);
      await tester.tap(find.text('Ещё раз'));
      await tester.pump(const Duration(milliseconds: 850));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(close, findsNothing);
      expect(find.text('Начать занятие'), findsOneWidget);
      await poke(1);
      expect(close, findsNothing);
      await press(tester, find.text('Начать занятие'));
      expect(find.text('Начать'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Night paper keeps the selected practice and the current daily step',
    (tester) async {
      phone(tester);
      final disk = _Local();
      final log = JournalLog(disk);
      log.record(
        dayOf(DateTime.now()),
        Track.focus,
        Attempt(
          1,
          const ExerciseScore(correct: 2, total: 3, insight: 'Сверь детали'),
          12,
        ),
      );
      addTearDown(() => ReaderOptions.night.value = false);
      await tester.pumpWidget(AxonApp(log: log, armor: ArmorController(disk)));
      await tester.pumpAndSettle();
      await press(tester, find.text('Практика'));
      await press(tester, find.text('Расследование'));
      await press(tester, find.text('Средне'));
      await press(tester, find.text('Сегодня'));
      await press(tester, find.byTooltip('Звук и оформление'));
      ReaderOptions.night.value = true;
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.text('Ночной выпуск'))).brightness,
        Brightness.dark,
      );
      await press(tester, find.byTooltip('Закрыть'));
      await press(tester, find.text('Практика'));
      expect(find.text('Начать: логика'), findsOneWidget);
      expect(find.textContaining('Свяжи несколько условий'), findsOneWidget);
      await press(tester, find.text('Сегодня'));
      await press(tester, find.text('Продолжить занятие'));
      expect(find.text('Закрыть кадр'), findsOneWidget);
      expect(
        log.edition(dayOf(DateTime.now())).attempts.single.score.correct,
        2,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Reduced motion opens the completed issue directly with each score accessible on narrow screens',
    (tester) async {
      phone(tester);
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      tester.platformDispatcher.textScaleFactorTestValue = 1.65;
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final disk = _Local();
      final log = JournalLog(disk);
      for (final track in Track.values) {
        log.record(
          dayOf(DateTime.now()),
          track,
          Attempt(
            1,
            ExerciseScore(correct: track.index, total: 3, insight: 'Разбор'),
            11,
          ),
        );
      }
      await tester.pumpWidget(AxonApp(log: log, armor: ArmorController(disk)));
      expect(find.byType(Wordmark), findsOneWidget);
      expect(find.text('Разбор'), findsOneWidget);
      for (final n in [0, 1, 2]) {
        final score = find.text('$n/3');
        await tester.ensureVisible(score);
        await tester.pumpAndSettle();
        expect(score.hitTestable(), findsOneWidget);
      }
      await press(tester, find.text('Посмотреть итоги'));
      expect(find.text('3/9'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  const attempt = Attempt(
    1,
    ExerciseScore(correct: 0, total: 1, insight: 'Личная заметка'),
    45,
  );

  testWidgets('A failed save can be retried without opening the stage scores', (
    tester,
  ) async {
    phone(tester);
    final disk = _Local()..offline = true;
    final log = JournalLog(disk);
    for (final track in Track.values) {
      log.record(20000, track, attempt);
    }
    await log.saved;
    await tester.pumpWidget(
      MaterialApp(home: ResultsPage(log: log, day: 20000)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Логика'), findsNothing);
    expect(find.text('Личная заметка'), findsOneWidget);
    disk.offline = false;
    await press(tester, find.text('Сохранить снова'));
    await log.saved;
    await tester.pumpAndSettle();
    expect(find.text('Сохранить снова'), findsNothing);
    final restored = JournalLog(disk);
    await restored.restore();
    expect(restored.edition(20000).complete, isTrue);
    expect(
      restored.edition(20000).attempts.last.score.insight,
      'Личная заметка',
    );
  });

  testWidgets('A reduced-motion award is already stamped on the first frame', (
    tester,
  ) async {
    phone(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final log = JournalLog(_Local());
    for (final track in Track.values) {
      log.record(20000, track, attempt);
    }
    await tester.pumpWidget(
      MaterialApp(home: ResultsPage(log: log, day: 20000, justCompleted: true)),
    );
    expect(find.text('НОВАЯ МАРКА'), findsOneWidget);
    expect(tester.widget<Dateline>(find.byType(Dateline)).date, dateOf(20000));
  });

  testWidgets(
    'Narrow progress separates time limits and opens the week without a second award',
    (tester) async {
      phone(tester);
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 1.65;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final disk = _Local();
      final log = JournalLog(disk);
      final today = dayOf(DateTime.now());
      for (final (i, offset) in [11, 4, 1, 0].indexed) {
        final day = today - offset;
        log.record(
          day,
          Track.focus,
          Attempt(
            i == 1 ? 2 : 1,
            ExerciseScore(correct: i, total: 3, insight: 'Марки'),
            10,
          ),
        );
        log.record(day, Track.memory, attempt);
        log.record(day, Track.logic, attempt);
      }
      await tester.pumpWidget(AxonApp(log: log, armor: ArmorController(disk)));
      await tester.pumpAndSettle();
      await press(tester, find.text('Прогресс'));
      Future<void> tapLabel(String title) async {
        final label = find.text(title);
        if (label.evaluate().isEmpty) {
          await tester.scrollUntilVisible(label, 180);
        }
        await press(tester, label.first);
      }

      await tapLabel('ИТОГИ НЕДЕЛИ');
      expect(find.text('3/7'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('5 С   /   1/3'), 180);
      expect(find.text('5 С   /   1/3'), findsOneWidget);
      await tapLabel('Открыть итоги дня');
      expect(find.text('МАРКА ВЫПУСКА'), findsOneWidget);
      expect(find.text('НОВАЯ МАРКА'), findsNothing);
      await press(tester, find.byTooltip('Назад'));
      await tester.drag(find.byType(ListView), const Offset(0, 1300));
      await tester.pumpAndSettle();
      await press(tester, find.byTooltip('Назад'));
      await tapLabel('Внимание');
      expect(find.text('Верно 5 из 6  ·  83%'), findsOneWidget);
      await tapLabel('30 дней');
      expect(find.text('Верно 5 из 9  ·  56%'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Точность по дням.*другая сложность')),
        findsOneWidget,
      );
      await tapLabel('5 с');
      await tester.drag(find.byType(ListView), const Offset(0, 1400));
      await tester.pumpAndSettle();
      expect(find.text('Верно 1 из 3  ·  33%'), findsOneWidget);
      expect(log.completedThrough(today), hasLength(4));
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'The finished cover shows the earned stamp and note, not a future issue',
    (tester) async {
      phone(tester);
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 1.65;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(() => ReaderOptions.night.value = false);
      final disk = _Local();
      final log = JournalLog(disk);
      final day = dayOf(DateTime.now());
      for (var offset = -10; offset <= 1; offset++) {
        if (offset == 0) continue;
        for (final track in Track.values) {
          log.record(day + offset, track, attempt);
        }
      }
      log.record(day, Track.focus, attempt);
      log.record(day, Track.memory, attempt);
      await tester.pumpWidget(AxonApp(log: log, armor: ArmorController(disk)));
      await tester.pumpAndSettle();
      expect(find.textContaining('МАРКА ДНЯ'), findsNothing);
      const note =
          'Чтобы восстановить порядок событий, найди признак, который менялся только в одну сторону.';
      log.record(
        day,
        Track.logic,
        const Attempt(
          1,
          ExerciseScore(correct: 1, total: 1, insight: note),
          14,
        ),
      );
      final mark = collectSheet(log.completedThrough(day), 1)[1];
      for (final night in [false, true]) {
        ReaderOptions.night.value = night;
        await tester.pumpAndSettle();
        expect(
          find.text('МАРКА ДНЯ / ${mark.stamp.motif.title.toUpperCase()}'),
          findsOneWidget,
        );
        expect(find.text(note), findsOneWidget);
        expect(find.text('Личная заметка'), findsNothing);
        await press(tester, find.text('Посмотреть итоги'));
        expect(find.text('1/3'), findsOneWidget);
        expect(find.text(mark.stamp.motif.title), findsOneWidget);
        expect(find.text(note), findsOneWidget);
        await press(tester, find.byTooltip('Назад'));
      }
      await tester.pumpWidget(const SizedBox());
    },
  );

  test(
    'Earn one original per completed issue, including zero scores and gaps',
    () async {
      final disk = _Local();
      final log = JournalLog(disk);
      log.record(90, Track.focus, attempt);
      log.record(90, Track.memory, attempt);
      expect(collectSheet(log.completedThrough(90), 0), isEmpty);
      for (var i = 0; i < 10; i++) {
        final day = 100 + 2 * i;
        for (final track in Track.values) {
          log.record(day, track, attempt);
        }
        log.record(day, Track.logic, attempt);
      }
      await log.saved;
      final first = collectSheet(log.completedThrough(108), 0);
      final saved = disk.saved;
      final restored = JournalLog(disk);
      await restored.restore();
      final history = restored.completedThrough(120);
      final sheet = collectSheet(history, 0);
      expect(sheet.map((mark) => mark.stamp.motif).toSet(), hasLength(9));
      expect(
        sheet.take(5).map((mark) => mark.stamp),
        first.map((mark) => mark.stamp),
      );
      final next = collectSheet(history, 1);
      expect(next.single.issue.day, 118);
      for (final (i, mark) in [...sheet, ...next].indexed) {
        expect(mark.issue.day, 100 + 2 * i);
        final originals = generateTimedAlbum(mark.issue.day)
            .expand((round) => round.original);
        expect(originals, contains(mark.stamp));
      }
      expect(disk.saved, saved);
    },
  );

  testWidgets(
    'Thoughts cross album leaves newest first and open the matching historical stamp',
    (tester) async {
      phone(tester);
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 1.65;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final disk = _Local();
      final log = JournalLog(disk);
      for (var day = 18000; day < 18010; day++) {
        for (final track in Track.values) {
          log.record(
            day,
            track,
            Attempt(
              1,
              ExerciseScore(
                correct: 0,
                total: 1,
                insight: '${track.label} $day',
              ),
              1,
              rules: day < 18009 ? null : Attempt.currentRules,
            ),
          );
        }
      }
      log.record(18010, Track.focus, attempt);
      await log.saved;
      final original = disk.saved;
      final restored = JournalLog(disk);
      await restored.restore();
      final history = restored.completedThrough(18010);
      final ninth = collectSheet(history, 0).last;
      await tester.pumpWidget(
        MaterialApp(
          home: Paper(
            background: InkColors.cream,
            child: StampAlbum(history: history),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String text) => press(tester, find.text(text));
      await tap('Мысли дня');
      final newest = find.text('Логика 18009');
      final previous = find.text('Логика 18008');
      await tester.scrollUntilVisible(previous, 180);
      expect(
        tester.getTopLeft(newest).dy,
        lessThan(tester.getTopLeft(previous).dy),
      );
      expect(find.text('Внимание 18009'), findsNothing);
      expect(find.text(attempt.score.insight), findsNothing);
      await press(tester, previous);
      expect(find.text('МАРКА № 09'), findsOneWidget);
      expect(find.bySemanticsLabel(ninth.stamp.description), findsOneWidget);
      await tap('К альбому');
      expect(find.text('Логика 18008'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Логика 18000'), 300);
      await tap('Логика 18000');
      expect(find.text('МАРКА № 01'), findsOneWidget);
      await tap('К альбому');
      await tester.scrollUntilVisible(find.text('Марки'), -300);
      await tap('Марки');
      expect(find.text('ЛИСТ 02'), findsOneWidget);
      expect(disk.saved, original);
    },
  );

  testWidgets(
    'Older results highlight their own leaf; paging and backs retain the right insight',
    (tester) async {
      phone(tester);
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 1.65;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final disk = _Local();
      final log = JournalLog(disk);
      for (var day = 18000; day < 18010; day++) {
        for (final track in Track.values) {
          log.record(
            day,
            track,
            Attempt(
              1,
              ExerciseScore(correct: 0, total: 1, insight: 'Заметка $day'),
              1,
            ),
          );
        }
      }
      await log.saved;
      await tester.pumpWidget(
        MaterialApp(home: ResultsPage(log: log, day: 18001)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Заметка 18001'), findsOneWidget);
      await press(tester, find.text('По этапам'));
      expect(find.text('0/1'), findsNWidgets(3));
      await press(tester, find.text('По этапам'));
      final open = find.text('Открыть альбом');
      await tester.scrollUntilVisible(open, 250);
      await press(tester, open);
      expect(find.text('ЛИСТ 01'), findsOneWidget);
      expect(find.text('ВСЕГО: 10'), findsOneWidget);
      await press(tester, find.bySemanticsLabel(RegExp(r'^Марка 2\.')));
      expect(find.text('Заметка 18001'), findsOneWidget);
      await press(tester, find.byTooltip('Назад'));
      await press(tester, find.byTooltip('Следующий лист'));
      expect(find.text('ЛИСТ 02'), findsOneWidget);
      expect(find.text('1 ИЗ 9'), findsOneWidget);
      await press(tester, find.bySemanticsLabel(RegExp(r'^Марка 1\.')));
      expect(find.text('Заметка 18009'), findsOneWidget);
      await press(tester, find.text('К альбому'));
      await press(tester, find.byTooltip('Предыдущий лист'));
      expect(find.text('9 ИЗ 9'), findsOneWidget);
    },
  );

  testWidgets(
    'Cover: only the current stage starts; finished days open results, not practice',
    (tester) async {
      phone(tester);
      final disk = _Local();
      final log = JournalLog(disk);
      final day = dayOf(DateTime.now());
      await tester.pumpWidget(AxonApp(log: log, armor: ArmorController(disk)));
      await tester.pumpAndSettle();
      for (var completed = 0; completed <= 3; completed++) {
        for (final track in Track.values) {
          await press(tester, find.text(track.label));
          if (track.index == completed) {
            expect(find.byType(TrainingRun), findsOneWidget);
            await press(
              tester,
              find.byTooltip(completed == 2 ? 'В журнал' : 'Выйти из задания'),
            );
          }
          expect(find.text('Практика'), findsOneWidget);
          expect(find.byType(PracticePage), findsNothing);
          expect(log.edition(day).attempts.length, completed);
        }
        if (completed < 3) {
          log.record(day, Track.values[completed], attempt);
          await tester.pumpAndSettle();
        }
      }
      await press(tester, find.text('Посмотреть итоги'));
      expect(find.text('Личная заметка'), findsOneWidget);
      await press(tester, find.text('В журнал'));
      await press(tester, find.text('Прогресс'));
      expect(find.text('ПОСЛЕДНИЕ 7 ДНЕЙ'), findsOneWidget);
      expect(find.byTooltip('Назад'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await press(tester, find.bySemanticsLabel(RegExp('Мой прогресс')));
      await press(tester, find.byTooltip('Об Axon и данных'));
      expect(find.byType(AboutAxon), findsOneWidget);
      expect(find.text('Сегодня'), findsNothing);
      await press(tester, find.byTooltip('Назад'));
      expect(find.text('ПОСЛЕДНИЕ 7 ДНЕЙ'), findsOneWidget);
      await press(tester, find.text('Практика'));
      expect(find.byType(PracticePage), findsOneWidget);
      expect(log.streak(day), 1);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Section changes preserve the selected case and scroll; one back returns to the cover',
    (tester) async {
      phone(tester);
      tester.view.physicalSize = const Size(320, 568);
      final disk = _Local();
      final log = JournalLog(disk);
      await tester.pumpWidget(AxonApp(log: log, armor: ArmorController(disk)));
      await tester.pumpAndSettle();
      Future<void> tap(String text) => press(tester, find.text(text));
      await tap('Практика');
      await tap('Логика');
      await tap('Средне');
      await press(tester, find.byTooltip('Следующее дело'));
      final start = find.text('Начать: логика');
      await tester.scrollUntilVisible(start, 200);
      await tester.ensureVisible(start);
      await tester.pumpAndSettle();
      final y = tester.getCenter(start).dy;
      await tap('Альбом');
      expect(find.text('ВСЕГО: 0'), findsOneWidget);
      await tap('Прогресс');
      await tap('Практика');
      expect(find.text('ДЕЛО 2 ИЗ 4'), findsOneWidget);
      expect(tester.getCenter(start).dy, closeTo(y, 1));
      await tap('Начать: логика');
      await tap('Всё равно открыть');
      expect(find.text('Сегодня'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('ДЕЛО 2 ИЗ 4'), findsOneWidget);
      await tap('Практика');
      expect(find.text('СВОБОДНЫЙ РЕЖИМ').hitTestable(), findsOneWidget);
      await tap('Прогресс');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Начать занятие'), findsOneWidget);
      expect(disk.saved, isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'An open album gets its first stamp and next leaf, with no second award from weekly results',
    (tester) async {
      phone(tester);
      final disk = _Local();
      final log = JournalLog(disk);
      final day = dayOf(DateTime.now());
      await tester.pumpWidget(AxonApp(log: log, armor: ArmorController(disk)));
      await tester.pumpAndSettle();
      Future<void> tap(String text) => press(tester, find.text(text));
      await tap('Альбом');
      expect(find.text('ВСЕГО: 0'), findsOneWidget);
      expect(find.text('Мысли дня'), findsNothing);
      for (var i = 9; i >= 0; i--) {
        await tap('Сегодня');
        for (final track in Track.values) {
          log.record(day - i, track, attempt);
        }
        await tester.pumpAndSettle();
        await tap('Альбом');
        expect(find.text('ВСЕГО: ${10 - i}'), findsOneWidget);
        expect(find.text(i == 0 ? 'ЛИСТ 02' : 'ЛИСТ 01'), findsOneWidget);
        if (i == 9 || i == 1) {
          await tap('Мысли дня');
          expect(find.text(attempt.score.insight), findsWidgets);
          await tap('Марки');
        }
      }
      await press(tester, find.byTooltip('Предыдущий лист'));
      await tap('Прогресс');
      await tap('Альбом');
      expect(find.text('9 ИЗ 9'), findsOneWidget);
      await tap('Прогресс');
      await tap('ИТОГИ НЕДЕЛИ');
      expect(find.text('Практика'), findsNothing);
      await tester.scrollUntilVisible(find.text('Открыть итоги дня'), 260);
      await tap('Открыть итоги дня');
      await tap('Открыть альбом');
      expect(find.text('ЛИСТ 02'), findsOneWidget);
      expect(find.text('Практика'), findsNothing);
      await press(tester, find.byTooltip('Назад'));
      expect(find.text('МАРКА ВЫПУСКА'), findsOneWidget);
      await tap('В журнал');
      expect(find.text('Посмотреть итоги'), findsOneWidget);
      await tap('Альбом');
      expect(find.text('9 ИЗ 9'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Navigation remains tappable above the bottom inset with enlarged text and reduced motion',
    (tester) async {
      phone(tester);
      tester.view.physicalSize = const Size(320, 568);
      tester.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPadding);
      tester.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final disk = _Local();
      final log = JournalLog(disk);
      await tester.pumpWidget(AxonApp(log: log, armor: ArmorController(disk)));
      for (final label in ['Практика', 'Альбом', 'Прогресс', 'Сегодня']) {
        final tab = find.text(label);
        expect(tab.hitTestable(), findsOneWidget);
        final rect = tester.getRect(
          find.ancestor(of: tab, matching: find.byType(InkWell)).first,
        );
        expect(rect.height, greaterThanOrEqualTo(48));
        expect(rect.bottom, closeTo(568 - 34, 1));
        await press(tester, tab);
        expect(
          tester.getSemantics(tab),
          isSemantics(isSelected: true, isButton: true, label: label),
        );
      }
      expect(find.text('Начать занятие'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Practice guards the archive and the same case as the daily run, even after changing level',
    (tester) async {
      phone(tester);
      final disk = _Local();
      final log = JournalLog(disk);
      const day = 21000;
      Future<void> practice() async {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: Paper(
              background: InkColors.cream,
              child: PracticePage(
                armor: ArmorController(disk),
                log: log,
                day: day,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await practice();
      final archive = find.text('Куда поставить броню?');
      await tester.scrollUntilVisible(archive, 250);
      await press(tester, archive);
      expect(find.text('ЭТО ДЕЛО ДНЯ'), findsOneWidget);
      await press(tester, find.text('Не раскрывать'));
      expect(disk.completed, isFalse);
      for (final track in Track.values) {
        log.record(day - 1, track, attempt);
      }
      await practice();
      await press(tester, find.text('Логика'));
      expect(find.text('ДЕЛО ДНЯ СКРЫТО'), findsOneWidget);
      expect(find.text('КОМУ НУЖЕН РАННИЙ КОФЕ?'), findsNothing);
      await press(tester, find.byTooltip('Предыдущее дело'));
      expect(find.text('НА ЧЁМ УСПЕЕШЬ?'), findsOneWidget);
      await press(tester, find.text('Начать: логика'));
      expect(find.text('ЗАГЛЯНУТЬ ВПЕРЁД?'), findsOneWidget);
      await press(tester, find.text('Не раскрывать'));
      expect(find.byType(TrainingRun), findsNothing);
      await press(tester, find.text('Средне'));
      expect(find.text('ГДЕ ДОЛЯ БРАКА ВЫШЕ?'), findsOneWidget);
      await press(tester, find.text('Легко'));
      await press(tester, find.text('Начать: логика'));
      expect(find.text('ЭТО ДЕЛО ДНЯ'), findsOneWidget);
      await press(tester, find.text('Не раскрывать'));
      expect(find.byType(TrainingRun), findsNothing);
      await press(tester, find.text('Начать: логика'));
      await press(tester, find.text('Всё равно открыть'));
      expect(find.text('КОМУ НУЖЕН РАННИЙ КОФЕ?'), findsOneWidget);
      expect(log.edition(day).attempts, isEmpty);
      log.record(day, Track.focus, attempt);
      log.record(day, Track.memory, attempt);
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: TrainingRun.daily(
            log: log,
            armor: ArmorController(disk),
            day: day,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('КОМУ НУЖЕН РАННИЙ КОФЕ?'), findsOneWidget);
    },
  );

  testWidgets(
    'Feedback is opt-in: eight calendar days, no answers or dates, removable before sharing',
    (tester) async {
      phone(tester);
      final disk = _Local();
      final log = JournalLog(disk);
      final today = dayOf(DateTime.now());
      for (final track in Track.values) {
        log.record(today - 8, track, attempt);
      }
      log.record(today - 7, Track.focus, attempt);
      log.record(today - 1, Track.focus, attempt);
      log.record(today - 1, Track.memory, attempt);
      log.record(today, Track.focus, attempt);
      await tester.pumpWidget(
        MaterialApp(
          home: AboutAxon(log: log, armor: ArmorController(disk)),
        ),
      );
      await tester.pumpAndSettle();
      await openFeedback(tester);
      const toggle = 'Добавить сводку за 8 дней';
      expect(find.byType(SelectableText), findsNothing);
      await press(tester, find.text(toggle));
      expect(find.byType(SelectableText), findsNothing);
      Future<void> confirm() =>
          press(tester, find.text('Подтвердить дату начала'));
      await confirm();
      String preview() =>
          tester.widget<SelectableText>(find.byType(SelectableText)).data!;
      expect(preview().split('\n').skip(1), [
        'Завершено этапов из 3',
        'D0:3  D1:1  D2:?  D3:?',
        'D4:?  D5:?  D6:?  D7:2',
        '? нет записи · — день ещё не наступил',
      ]);
      await press(tester, find.byTooltip('Днём позже'));
      expect(find.byType(SelectableText), findsNothing);
      await confirm();
      expect(preview(), contains('D6:2  D7:1'));
      await press(tester, find.byTooltip('Днём позже'));
      await confirm();
      expect(preview(), contains('D7:—'));
      await press(tester, find.text(toggle));
      expect(find.byType(SelectableText), findsNothing);
      await tester.enterText(find.byType(TextField), 'Понятно');
      await tester.pumpAndSettle();
      expect(preview().split('\n').last, 'Понятно');
      expect(preview(), isNot(contains('D0')));
    },
  );

  testWidgets('Unwritten stages are labelled until a successful retry', (
    tester,
  ) async {
    phone(tester);
    final disk = _Local()..offline = true;
    final log = JournalLog(disk);
    log.record(dayOf(DateTime.now()), Track.focus, attempt);
    await log.saved;
    await tester.pumpWidget(
      MaterialApp(
        home: AboutAxon(log: log, armor: ArmorController(disk)),
      ),
    );
    await tester.pumpAndSettle();
    await openFeedback(tester);
    await press(tester, find.text('Добавить сводку за 8 дней'));
    await press(tester, find.text('Подтвердить дату начала'));
    String report() =>
        tester.widget<SelectableText>(find.byType(SelectableText)).data!;
    expect(report(), contains('Не все результаты сохранены'));
    expect(report(), contains('D0:1  D1:—'));
    disk.offline = false;
    await press(tester, find.text('Сохранить снова'));
    await log.saved;
    expect(report(), isNot(contains('Не все результаты сохранены')));
    expect(disk.saved, isNotNull);
  });

  testWidgets(
    'A completed pilot day still allows a four-stamp practice at a different pace',
    (tester) async {
      phone(tester);
      final disk = _Local();
      final log = JournalLog(disk);
      final day = dayOf(DateTime.now());
      for (final track in Track.values) {
        log.record(day, track, attempt);
      }
      await log.saved;
      final original = disk.saved;
      await tester.pumpWidget(AxonApp(log: log, armor: ArmorController(disk)));
      await tester.pumpAndSettle();
      await press(tester, find.text('Практика'));
      await press(tester, find.text('Средний'));
      final start = find.text('Начать: внимание');
      await tester.ensureVisible(start);
      await tester.pumpAndSettle();
      await tester.tap(start);
      await tester.pump();
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 4900));
        expect(find.text('ЗАПОМНИ МАРКИ'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('НАЙДИ ПОДМЕНУ'), findsOneWidget);
        final tiles = find.byType(StampTile);
        expect(tiles, findsNWidgets(4));
        await press(tester, tiles.first);
        if (i < 2) {
          await tester.tap(find.text(i == 0 ? 'Второй раунд' : 'Третий раунд'));
          await tester.pump();
        }
      }
      await press(tester, find.text('Завершить тренировку'));
      expect(find.textContaining('УРОВЕНЬ 2'), findsOneWidget);
      await press(tester, find.text('В журнал'));
      expect(find.text('Посмотреть итоги'), findsOneWidget);
      await log.saved;
      expect(disk.saved, original);
      await press(tester, find.text('Альбом'));
      expect(find.text('ВСЕГО: 1'), findsOneWidget);
      expect(log.streak(day), 1);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'The daily suggestion follows past results; exit and reselect do not reroll the sheet',
    (tester) async {
      phone(tester);
      final disk = _Local();
      final log = JournalLog(disk);
      final day = dayOf(DateTime.now());
      for (final prior in [day - 2, day - 1]) {
        for (final track in Track.values) {
          log.record(
            prior,
            track,
            const Attempt(
              1,
              ExerciseScore(correct: 3, total: 3, insight: 'Разбор'),
              30,
            ),
          );
        }
      }
      await tester.pumpWidget(AxonApp(log: log, armor: ArmorController(disk)));
      await tester.pumpAndSettle();
      Future<List<Stamp>> start({bool change = false}) async {
        await press(tester, find.text('Начать занятие'));
        expect(
          tester.widget<FocusLevels>(find.byType(FocusLevels)).value,
          FocusPace.medium,
        );
        if (change) await press(tester, find.text('Сложный'));
        await tester.tap(find.text('Начать'));
        await tester.pump();
        return tester
            .widgetList<StampTile>(find.byType(StampTile))
            .map((tile) => tile.stamp)
            .toList();
      }

      final sheet = await start();
      expect(sheet, hasLength(4));
      await press(tester, find.byTooltip('Выйти из задания'));
      expect(await start(change: true), sheet);
      expect(log.edition(day).attempts, isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Harbor practice at every level leaves the daily station and archive untouched',
    (tester) async {
      phone(tester);
      final disk = _Local();
      final log = JournalLog(disk);
      final day = dayOf(DateTime.now());
      for (final track in Track.values) {
        log.record(day - 1, track, attempt);
      }
      log.record(day, Track.focus, attempt);
      await log.saved;
      final original = disk.saved;
      await tester.pumpWidget(AxonApp(log: log, armor: ArmorController(disk)));
      await tester.pumpAndSettle();
      Future<void> tap(String text) => press(tester, find.text(text));
      await tap('Практика');
      await tap('Память');
      await tap('Порт');
      for (final (index, label) in ['Легко', 'Средне', 'Сложно'].indexed) {
        await tap(label);
        await tap('Начать: память');
        expect(find.text('В ПОРТУ'), findsOneWidget);
        await tap('Закрыть кадр');
        final total = 3 + 2 * index;
        for (var i = 1; i <= total; i++) {
          await press(tester, find.byType(OutlinedButton).first);
          await tap(i == total ? 'Сверить с кадром' : 'Дальше');
        }
        expect(find.text('СНОВА В ПОРТУ'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('Завершить тренировку'), 400);
        await tap('Завершить тренировку');
        await tap('К другим заданиям');
        expect(log.completedThrough(day), hasLength(1));
        expect(log.streak(day), 1);
        expect(log.edition(day).attempts, hasLength(1));
        expect(disk.saved, original);
      }
      await tap('Сегодня');
      await tap('Продолжить занятие');
      expect(find.text('НА ПЕРРОНЕ'), findsOneWidget);
      await press(tester, find.byTooltip('Выйти из задания'));
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Practice opens another case and never advances the daily programme',
    (tester) async {
      phone(tester);
      final disk = _Local();
      final log = JournalLog(disk);
      await tester.pumpWidget(
        MaterialApp(
          home: Paper(
            background: InkColors.cream,
            child: PracticePage(
              armor: ArmorController(disk),
              log: log,
              day: 20001,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await press(tester, find.text('Логика'));
      await press(tester, find.text('Средне'));
      await press(tester, find.byTooltip('Следующее дело'));
      await press(tester, find.text('Начать: логика'));
      await press(tester, find.text('Всё равно открыть'));
      await press(tester, find.text('На втором посту'));
      await press(tester, find.text('Проверить версию'));
      await press(tester, find.text('Завершить тренировку'));
      expect(find.text('100%'), findsOneWidget);
      expect(log.edition(20001).attempts, isEmpty);
      expect(disk.saved, isNull);
    },
  );

  testWidgets(
    'Yesterday incomplete stage stays yesterday on the cover and in the voluntary summary after reload',
    (tester) async {
      phone(tester);
      final disk = _Local();
      final today = dayOf(DateTime.now());
      final previous = JournalLog(disk);
      previous.record(today - 1, Track.focus, attempt);
      await previous.saved;
      final log = JournalLog(disk);
      await log.restore();
      await tester.pumpWidget(AxonApp(log: log, armor: ArmorController(disk)));
      await tester.pumpAndSettle();
      expect(log.edition(today - 1).attempts.length, 1);
      expect(log.edition(today).attempts, isEmpty);
      expect(find.text('Начать занятие'), findsOneWidget);
      expect(find.textContaining('0 ИЗ 3'), findsOneWidget);
      await press(tester, find.text('Начать занятие'));
      expect(find.text('7 секунд'), findsOneWidget);
      await press(tester, find.text('Средний'));
      expect(log.edition(today).attempts, isEmpty);
      await press(tester, find.byTooltip('Выйти из задания'));
      expect(find.text('Начать занятие'), findsOneWidget);
      await press(tester, find.text('Прогресс'));
      await press(tester, find.byTooltip('Об Axon и данных'));
      await openFeedback(tester);
      await press(tester, find.text('Добавить сводку за 8 дней'));
      await press(tester, find.text('Подтвердить дату начала'));
      final report = tester
          .widget<SelectableText>(find.byType(SelectableText))
          .data!;
      expect(report, contains('D0:1  D1:?  D2:—'));
      expect(log.edition(today).attempts, isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Cancelling erase keeps history and archive mark; confirming clears both and persists after reload',
    (tester) async {
      phone(tester);
      final disk = _Local();
      final day = dayOf(DateTime.now());
      final log = JournalLog(disk);
      final armor = ArmorController(disk);
      await disk.complete();
      await armor.restore();
      for (final track in Track.values) {
        log.record(day, track, attempt);
      }
      await log.saved;
      expect(armor.value.progress, Progress.completed);
      await tester.pumpWidget(AxonApp(log: log, armor: armor));
      await tester.pumpAndSettle();
      await press(tester, find.text('Альбом'));
      expect(find.text('ВСЕГО: 1'), findsOneWidget);
      await press(tester, find.text('Практика'));
      await press(tester, find.text('Логика'));
      await press(tester, find.text('Прогресс'));
      await press(tester, find.byTooltip('Об Axon и данных'));
      final eraseButton = find.text('Удалить прогресс на устройстве');
      await tester.scrollUntilVisible(eraseButton, 300);
      await press(tester, eraseButton);
      await press(tester, find.text('Отмена'));
      expect(find.byType(AboutAxon), findsOneWidget);
      expect(log.edition(day).complete, isTrue);
      expect(armor.value.progress, Progress.completed);
      final afterCancel = JournalLog(disk);
      await afterCancel.restore();
      expect(afterCancel.edition(day).complete, isTrue);
      expect(await disk.hasCompleted(), isTrue);
      await press(tester, eraseButton);
      await press(tester, find.text('Удалить'));
      expect(find.byType(AboutAxon), findsNothing);
      expect(find.text('Начать занятие'), findsOneWidget);
      expect(find.textContaining('0 ИЗ 3'), findsOneWidget);
      expect(log.edition(day).attempts, isEmpty);
      expect(armor.value.progress, Progress.fresh);
      await press(tester, find.text('Альбом'));
      expect(find.text('ВСЕГО: 0'), findsOneWidget);
      await press(tester, find.text('Практика'));
      expect(find.byType(FocusLevels), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Куда поставить броню?'), 260);
      await press(tester, find.text('Куда поставить броню?'));
      expect(find.text('ЭТО ДЕЛО ДНЯ'), findsOneWidget);
      await press(tester, find.text('Не раскрывать'));
      final reloadedLog = JournalLog(disk);
      final reloadedArmor = ArmorController(disk);
      await reloadedLog.restore();
      await reloadedArmor.restore();
      await tester.pumpWidget(
        AxonApp(key: UniqueKey(), log: reloadedLog, armor: reloadedArmor),
      );
      await tester.pumpAndSettle();
      expect(reloadedLog.edition(day).attempts, isEmpty);
      expect(reloadedArmor.value.progress, Progress.fresh);
      expect(find.text('Начать занятие'), findsOneWidget);
      expect(find.text('Куда поставить броню?'), findsOneWidget);
      await press(tester, find.text('Прогресс'));
      await tester.scrollUntilVisible(find.text('Альбом марок'), 240);
      await press(tester, find.text('Альбом марок'));
      expect(find.text('ВСЕГО: 0'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Марка \d+\.')), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
