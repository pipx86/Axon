import 'package:axon/features/logic/logic.dart';
import 'package:axon/training/exercise.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  void phone(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<ExerciseSession> open(
    WidgetTester tester,
    List<ExerciseScore> results, {
    required int level,
    required int seed,
    bool daily = false,
    VoidCallback? onExit,
  }) async {
    final session = ExerciseSession(
      track: Track.logic,
      level: level,
      seed: seed,
      daily: daily,
      onExit: onExit ?? () => fail('Unexpected exit'),
      onComplete: results.add,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: LogicExercise(key: UniqueKey(), session: session),
      ),
    );
    await tester.pumpAndSettle();
    return session;
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final finder = find.text(label);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  const answers = [
    [
      'Случайных жителей квартала',
      'По свету не определить',
      'Срочное с квадратом',
      'Солнце, с удобрением',
      'Снимок В',
      'Один',
      'Трамвай Б',
    ],
    ['На линии В', 'На втором посту', 'Один из двух', '«Оса»'],
    ['40 %', 'В третьей коробке', 'У Марка', 'На востоке'],
  ];
  for (var level = 1; level <= answers.length; level++) {
    testWidgets(
      'Level $level: each case has a distinct solution and a takeaway',
      (tester) async {
        phone(tester, const Size(390, 844));
        final insights = <String>{};
        expect(casesPerLevel(level), answers[level - 1].length);
        for (var seed = 0; seed < casesPerLevel(level); seed++) {
          final results = <ExerciseScore>[];
          final session = await open(tester, results, level: level, seed: seed);
          final answer = answers[level - 1][seed];
          expect(find.byType(OutlinedButton), findsNWidgets(3));
          expect(
            tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
            isNull,
          );
          await tap(tester, answer);
          await tap(tester, 'Проверить версию');
          expect(results, isEmpty);
          expect(find.textContaining('ВЕРНО ·'), findsOneWidget);
          expect(find.textContaining('. $answer'), findsOneWidget);
          await tap(tester, session.finishLabel);
          expect(results.single.correct, 1);
          expect(results.single.total, 1);
          expect(insights.add(results.single.insight), isTrue);
          expect(find.text(results.single.insight), findsOneWidget);
        }
      },
    );
  }

  testWidgets(
    'Picture overrides the provisional choice, not the checked answer',
    (tester) async {
      phone(tester, const Size(390, 844));
      final results = <ExerciseScore>[];
      final session = await open(
        tester,
        results,
        level: 2,
        seed: casesPerLevel(2) + 1,
        daily: true,
      );
      await tap(tester, 'На втором посту');
      final clocks = find.bySemanticsLabel(RegExp('Пост А записал'));
      final plate = tester.getRect(clocks);
      await tester.tapAt(Offset(plate.left + plate.width / 6, plate.center.dy));
      await tester.pumpAndSettle();
      await tap(tester, 'Проверить версию');
      expect(find.textContaining('семь минут вместо трёх'), findsOneWidget);
      expect(find.text('Б. На втором посту'), findsOneWidget);
      expect(find.text('Б · 12:01'), findsOneWidget);
      expect(results, isEmpty);
      await tap(tester, session.finishLabel);
      await tap(tester, session.finishLabel);
      expect(results.single.correct, 0);
      expect(results.single.total, 1);
    },
  );

  testWidgets(
    'A different wrong guess gets its own explanation; exit never scores',
    (tester) async {
      phone(tester, const Size(375, 667));
      final results = <ExerciseScore>[];
      var exits = 0;
      await open(tester, results, level: 2, seed: 1, onExit: () => exits++);
      await tap(tester, 'На третьем посту');
      await tap(tester, 'Проверить версию');
      expect(find.textContaining('раньше, чем на второй'), findsOneWidget);
      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();
      expect(exits, 1);
      expect(results, isEmpty);
    },
  );

  testWidgets(
    'New cases: a wrong choice gets specific evidence on a short screen',
    (tester) async {
      phone(tester, const Size(320, 568));
      for (final (seed, choice, evidence) in [
        (4, 'Снимок Б', 'при самой высокой воде'),
        (5, 'Три', 'Перепечатка не добавляет'),
        (6, 'Трамвай В', 'даже без ожидания'),
      ]) {
        final results = <ExerciseScore>[];
        final session = await open(tester, results, level: 1, seed: seed);
        await tap(tester, choice);
        await tap(tester, 'Проверить версию');
        expect(find.textContaining(evidence), findsOneWidget);
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
        await tester.pumpAndSettle();
        await tap(tester, session.finishLabel);
        expect(results.single.correct, 0);
      }
    },
  );

  testWidgets('Maximum seed, large type and reduced motion on a short phone', (
    tester,
  ) async {
    phone(tester, const Size(320, 568));
    final dispatcher = tester.platformDispatcher;
    dispatcher.textScaleFactorTestValue = 1.8;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearTextScaleFactorTestValue);
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
    final results = <ExerciseScore>[];
    final session = await open(tester, results, level: 3, seed: 0x7fffffff);
    await tap(tester, 'На востоке');
    await tap(tester, 'Проверить версию');
    expect(find.text('В · 4/8'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1800));
    await tester.pumpAndSettle();
    await tap(tester, session.finishLabel);
    expect(results.single.correct, 1);
  });
}
