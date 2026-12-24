import 'package:axon/features/memory/harbor.dart';
import 'package:axon/features/memory/memory.dart';
import 'package:axon/features/memory/scene.dart';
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

  test('A seed restores the scene, question order and all alternatives', () {
    for (final level in [1, 2, 3]) {
      final descriptions = <String>{};
      for (final seed in [0, 27, 445, 0x7fffffff]) {
        final scene = StationScene(seed: seed, level: level);
        final replay = StationScene(seed: seed, level: level);
        descriptions.add(scene.description);
        expect(replay.description, scene.description);
        expect(
          replay.questions.map((q) => q.detail),
          scene.questions.map((q) => q.detail),
        );
        expect(
          replay.questions.map((q) => q.options),
          scene.questions.map((q) => q.options),
        );
      }
      expect(descriptions, hasLength(4));
    }
  });

  test('Every item is distinct and solvable, including clock and reversed sign pairs', () {
    for (final level in [1, 2, 3]) {
      for (var seed = 0; seed < 80; seed++) {
        final scene = StationScene(seed: seed, level: level);
        final details = scene.questions.map((q) => q.detail).toSet();
        expect(details, hasLength(2 * level + 1));
        expect(scene.questions, hasLength(details.length));
        final fine = details.intersection({
          Detail.clock,
          Detail.birds,
          Detail.sticker,
          Detail.baggage,
        });
        expect(fine, hasLength([0, 2, 3][level - 1]));
        if (level >= 2) {
          expect(details, containsAll([Detail.locomotive, Detail.sign]));
        }
        if (level == 3) {
          expect(details, containsAll([Detail.baggage, Detail.window]));
          expect(
            scene.description,
            contains(scene.answer(Detail.window).toLowerCase()),
          );
        }
        for (final question in scene.questions) {
          final options = question.options;
          expect(options.toSet(), hasLength(options.length));
          expect(options, contains(scene.answer(question.detail)));
          expect(
            options.length,
            level > 1
                ? 4
                : question.detail == Detail.cab
                ? 2
                : 3,
          );
          if (question.detail == Detail.locomotive) {
            final color = scene.blue ? 'Синий' : 'Оранжевый';
            final side = scene.cabRight ? 'справа' : 'слева';
            expect(scene.answer(question.detail), '$color · $side');
            expect(options.where((s) => s.startsWith(color)), hasLength(2));
            expect(options.where((s) => s.endsWith(side)), hasLength(2));
          }
          if (question.detail == Detail.baggage) {
            final object = scene.luggage.label;
            final sticker = scene.sticker.label.toLowerCase();
            expect(scene.answer(question.detail), '$object и $sticker');
            expect(options.where((s) => s.startsWith(object)), hasLength(2));
            expect(options.where((s) => s.endsWith(sticker)), hasLength(2));
          }
          if (question.detail == Detail.clock) {
            for (final time in options) {
              expect(time, matches(RegExp(r'^([1-9]|1[0-2]):(00|15|45)$')));
            }
            expect(
              options,
              contains(
                '${scene.hour}:${scene.minute.toString().padLeft(2, '0')}',
              ),
            );
          }
          if (level >= 2 && question.detail == Detail.sign) {
            expect(
              options,
              contains('${scene.number % 10}${scene.number ~/ 10}'),
            );
          }
        }
      }
    }
  });

  test('Hard clock pairs never hinge on reading adjacent hours at :45', () {
    final times = <String>{};
    for (var seed = 0; seed < 100; seed++) {
      final scene = StationScene(seed: seed, level: 3);
      final question = scene.questions.singleWhere(
        (q) => q.detail == Detail.clock,
      );
      times.add(scene.answer(Detail.clock));
      final hours = question.options
          .map((s) => int.parse(s.split(':').first))
          .toSet();
      expect(hours, hasLength(2));
      final gap = (hours.first - hours.last).abs();
      expect(gap, inInclusiveRange(2, 10), reason: question.options.toString());
      for (final hour in hours) {
        expect(question.options, containsAll(['$hour:15', '$hour:45']));
      }
    }
    expect(times, containsAll(['11:45', '12:45', '5:45', '6:45']));
  });

  test('Harbor questions have one solution, balanced pairs and no hints from earlier answers', () {
    for (final level in [1, 2, 3]) {
      final flags = <String>{};
      final cargo = <String>{};
      for (var seed = 0; seed < 100; seed++) {
        final scene = HarborScene(seed: seed, level: level);
        final details = scene.questions.map((q) => q.detail).toSet();
        expect(details, hasLength(2 * level + 1));
        expect(
          details,
          isNot(containsAll([HarborDetail.cargo, HarborDetail.symbol])),
        );
        if (level >= 2) {
          expect(details, containsAll([HarborDetail.flag, HarborDetail.pier]));
        }
        if (level == 3) {
          expect(details, containsAll([HarborDetail.ring, HarborDetail.cargo]));
        }
        for (final q in scene.questions) {
          final correct = scene.answer(q.detail);
          expect(q.options, contains(correct));
          expect(q.options.toSet(), hasLength(level == 1 ? 3 : 4));
          if (q.detail == HarborDetail.pier && level > 1) {
            for (final n in q.options) {
              expect(q.options, contains('${n[1]}${n[0]}'));
            }
          }
          if (q.detail == HarborDetail.flag || q.detail == HarborDetail.cargo) {
            (q.detail == HarborDetail.flag ? flags : cargo).add(correct);
            expect(scene.description, contains(correct.toLowerCase()));
            final pair = correct.split(', ');
            expect(
              q.options.where((s) => s.startsWith(pair.first)),
              hasLength(2),
            );
            expect(q.options.where((s) => s.endsWith(pair.last)), hasLength(2));
          }
        }
      }
      if (level >= 2) expect(flags, hasLength(4));
      if (level == 3) expect(cargo, hasLength(8));
    }
  });

  Future<void> open(
    WidgetTester tester,
    ExerciseSession session, {
    double scale = 1,
    MemoryPlace place = MemoryPlace.station,
  }) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: MemoryExercise(session: session, place: place),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(
    WidgetTester tester,
    String label, {
    bool twice = false,
  }) async {
    final control = find.text(label, skipOffstage: false);
    await tester.ensureVisible(control);
    await tester.pumpAndSettle();
    await tester.tap(control);
    if (twice) await tester.tap(control);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Harbor hides all clues, then reviews the exact missed pair on a short screen',
    (tester) async {
      final results = <ExerciseScore>[];
      final session = ExerciseSession(
        track: Track.memory,
        seed: 22,
        level: 3,
        daily: false,
        onExit: () => fail('Unexpected exit'),
        onComplete: results.add,
      );
      final scene = HarborScene(seed: session.seed, level: session.level);
      await open(tester, session, scale: 1.65, place: MemoryPlace.harbor);
      final poster = find.bySemanticsLabel(scene.description);
      expect(poster, findsOneWidget);
      await press(tester, 'Закрыть кадр');
      final wrong = scene.questions
          .singleWhere((q) => q.detail == HarborDetail.cargo)
          .options
          .firstWhere((s) => s != scene.answer(HarborDetail.cargo));
      for (final q in scene.questions) {
        expect(poster, findsNothing);
        expect(find.text(q.detail.prompt.toUpperCase()), findsOneWidget);
        await press(
          tester,
          q.detail == HarborDetail.cargo ? wrong : scene.answer(q.detail),
        );
        await press(
          tester,
          q == scene.questions.last ? 'Сверить с кадром' : 'Дальше',
          twice: true,
        );
      }
      expect(results, isEmpty);
      expect(poster, findsOneWidget);
      expect(find.text('Твой ответ: $wrong'), findsOneWidget);
      expect(find.text(scene.answer(HarborDetail.cargo)), findsOneWidget);
      expect(find.text(HarborDetail.cargo.tip), findsOneWidget);
      await press(tester, session.finishLabel, twice: true);
      expect(results.single.correct, 6);
      expect(results.single.total, 7);
    },
  );

  testWidgets(
    'Closing the picture also removes its description; exit does not score',
    (tester) async {
      var exits = 0;
      final results = <ExerciseScore>[];
      final session = ExerciseSession(
        track: Track.memory,
        seed: 0,
        level: 1,
        daily: false,
        onExit: () => exits++,
        onComplete: results.add,
      );
      final scene = StationScene(seed: session.seed, level: session.level);
      await open(tester, session);
      final description = find.bySemanticsLabel(scene.description);
      expect(description, findsOneWidget);
      await press(tester, 'Закрыть кадр');
      expect(description, findsNothing);
      for (final q in scene.questions.skip(1)) {
        expect(find.text(q.detail.prompt.toUpperCase()), findsNothing);
      }
      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();
      expect(exits, 1);
      expect(results, isEmpty);
    },
  );

  testWidgets(
    'Large text: confirm once, reveal all evidence, finish only at the end',
    (tester) async {
      final results = <ExerciseScore>[];
      final session = ExerciseSession(
        track: Track.memory,
        seed: 0x7fffffff,
        level: 3,
        daily: true,
        onExit: () => fail('Unexpected exit'),
        onComplete: results.add,
      );
      final scene = StationScene(seed: session.seed, level: session.level);
      await open(tester, session, scale: 1.65);
      await press(tester, 'Закрыть кадр');
      final wrong = <String>[];
      for (final (index, question) in scene.questions.indexed) {
        expect(find.text(question.detail.prompt.toUpperCase()), findsOneWidget);
        expect(find.bySemanticsLabel(scene.description), findsNothing);
        final action = find.byType(FilledButton, skipOffstage: false);
        expect(tester.widget<FilledButton>(action).enabled, isFalse);
        final correct = scene.answer(question.detail);
        final other = question.options.firstWhere(
          (option) => option != correct,
        );
        await press(tester, other);
        if (index.isEven) {
          await press(tester, correct);
        } else {
          wrong.add(other);
        }
        await press(
          tester,
          index == scene.questions.length - 1 ? 'Сверить с кадром' : 'Дальше',
          twice: true,
        );
      }
      expect(results, isEmpty);
      expect(find.bySemanticsLabel(scene.description), findsOneWidget);
      for (final question in scene.questions) {
        expect(
          find.text(question.detail.caption.toUpperCase()),
          findsOneWidget,
        );
        expect(find.text(scene.answer(question.detail)), findsWidgets);
      }
      for (final response in wrong) {
        expect(find.text('Твой ответ: $response'), findsWidgets);
      }
      expect(find.text('Верно'), findsNWidgets(4));
      await press(tester, session.finishLabel, twice: true);
      expect(results.single.correct, 4);
      expect(results.single.total, 7);
    },
  );
}
