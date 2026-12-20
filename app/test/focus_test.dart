import 'package:axon/features/focus/album.dart';
import 'package:axon/features/focus/focus.dart';
import 'package:axon/training/exercise.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test(
    'Every print has exactly one describable change, including seed limits',
    () {
      for (final seed in [for (var i = 0; i < 32; i++) i, 0x7fffffff]) {
        var previousSize = 0;
        for (var level = 1; level <= 3; level++) {
          final album = generateAlbum(seed: seed, level: level);
          final replay = generateAlbum(seed: seed, level: level);
          final targets = <Motif>{};
          final positions = <int>{};
          final size = album.first.original.length;
          expect(size, greaterThan(previousSize));
          previousSize = size;
          for (final (index, round) in album.indexed) {
            final stamps = round.original;
            expect(stamps, hasLength(size));
            expect(stamps.map((s) => s.motif).toSet(), hasLength(size));
            expect(stamps, replay[index].original);
            expect(positions.add(round.target), isTrue);
            expect(targets.add(stamps[round.target].motif), isTrue);
            for (final (i, before) in stamps.indexed) {
              final after = round.copyAt(i);
              expect(after, replay[index].copyAt(i));
              if (i != round.target) {
                expect(after, before);
                continue;
              }
              expect(after.motif, before.motif);
              expect(after.large != before.large, after.small == before.small);
              expect(after.description, isNot(before.description));
              expect(round.difference(after), isNot(round.difference(before)));
            }
          }
        }
      }
    },
  );

  Future<void> open(
    WidgetTester tester,
    ExerciseSession session,
    Size size,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FocusExercise(session: session)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Finder tile(int index, Stamp stamp) =>
      find.bySemanticsLabel('Марка ${index + 1}. ${stamp.description}');

  testWidgets(
    'Only a first tap on a copy counts; completing twice is harmless',
    (tester) async {
      final scores = <ExerciseScore>[];
      final session = ExerciseSession(
        track: Track.focus,
        seed: 0,
        level: 3,
        daily: true,
        onExit: () => fail('Unexpected exit'),
        onComplete: scores.add,
      );
      await open(tester, session, const Size(390, 844));
      final album = generateAlbum(seed: session.seed, level: session.level);
      for (final (i, round) in album.indexed) {
        final target = round.target;
        final before = round.original[target];
        final after = round.copyAt(target);
        await press(tester, find.text('Показать копию'));
        expect(tile(target, after), findsOneWidget);
        expect(tile(target, before), findsNothing);
        expect(
          tester.getSemantics(tile(target, after)),
          isSemantics(
            label: 'Марка ${target + 1}. ${after.description}',
            isButton: true,
            hasTapAction: true,
          ),
        );
        await press(tester, find.text('Сверить с оригиналом'));
        await press(tester, tile(target, before));
        await press(tester, find.text('Вернуться к копии'));

        final wrong = (target + 1) % round.original.length;
        final correctTile = tile(target, after);
        final wrongTile = tile(wrong, round.copyAt(wrong));
        await tester.tap(i == 0 ? wrongTile : correctTile);
        await tester.tap(correctTile);
        await tester.pumpAndSettle();
        expect(find.text(round.difference(before)), findsOneWidget);
        expect(find.text(round.difference(after)), findsOneWidget);
        expect(scores, isEmpty);
        if (i < album.length - 1) {
          await press(tester, find.text('Следующий лист'));
        }
      }
      final finish = find.text(session.finishLabel);
      await tester.ensureVisible(finish);
      await tester.pumpAndSettle();
      await tester.tap(finish);
      await tester.tap(finish);
      await tester.pumpAndSettle();
      expect(scores.single.correct, album.length - 1);
      expect(scores.single.total, album.length);
    },
  );

  testWidgets(
    'A short screen with enlarged text and reduced motion allows a perfect run',
    (tester) async {
      final dispatcher = tester.platformDispatcher;
      dispatcher.textScaleFactorTestValue = 1.8;
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(dispatcher.clearTextScaleFactorTestValue);
      addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
      final scores = <ExerciseScore>[];
      final session = ExerciseSession(
        track: Track.focus,
        seed: 0x7fffffff,
        level: 1,
        daily: false,
        onExit: () => fail('Unexpected exit'),
        onComplete: scores.add,
      );
      await open(tester, session, const Size(320, 568));
      final album = generateAlbum(seed: session.seed, level: session.level);
      for (final (i, round) in album.indexed) {
        await press(tester, find.text('Показать копию', skipOffstage: false));
        await press(tester, tile(round.target, round.replacement));
        await press(
          tester,
          find.text(
            i == album.length - 1 ? session.finishLabel : 'Следующий лист',
            skipOffstage: false,
          ),
        );
      }
      expect(scores.single.correct, album.length);
      expect(scores.single.total, album.length);
    },
  );
}
