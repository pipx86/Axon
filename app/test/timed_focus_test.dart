import 'package:axon/features/focus/album.dart';
import 'package:axon/features/focus/focus.dart';
import 'package:axon/features/focus/timed_focus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Three different targets, one changed detail, subtle final print', () {
    for (final seed in [for (var i = 0; i < 80; i++) i, 0x7fffffff]) {
      final rounds = generateTimedAlbum(seed);
      expect(rounds.map((r) => r.target).toSet(), hasLength(3));
      expect(rounds.map((r) => r.replacement.motif).toSet(), hasLength(3));
      for (final round in rounds) {
        expect(round.original, hasLength(4));
        expect(round.original.map((s) => s.motif).toSet(), hasLength(4));
        for (final (i, stamp) in round.original.indexed) {
          final copy = round.copyAt(i);
          expect(copy.motif, stamp.motif);
          if (round.target != i) {
            expect(copy, stamp);
          } else {
            expect(stamp.large != copy.large, stamp.small == copy.small);
            expect(round.difference(stamp), isNot(round.difference(copy)));
          }
        }
      }
      expect(
        rounds.first.replacement.large,
        isNot(rounds.first.original[rounds.first.target].large),
      );
      expect(
        rounds.last.replacement.small,
        isNot(rounds.last.original[rounds.last.target].small),
      );
    }
  });

  Future<void> start(
    WidgetTester tester, {
    bool reduced = false,
    String level = 'Лёгкий',
  }) async {
    tester.view.physicalSize = reduced
        ? const Size(320, 568)
        : const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    if (reduced) {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    await tester.pumpWidget(const MaterialApp(home: TimedFocus.preview()));
    await tester.pumpAndSettle();
    final selected = find.text(level);
    await tester.ensureVisible(selected);
    await tester.pumpAndSettle();
    await tester.tap(selected);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Начать'));
    await tester.pump();
  }

  final tiles = find.byType(StampTile);
  List<Stamp> printAt(WidgetTester tester) =>
      tester.widgetList<StampTile>(tiles).map((w) => w.stamp).toList();

  for (final (level, seconds, reduced) in [
    ('Лёгкий', 7, false),
    ('Средний', 5, false),
    ('Сложный', 3, true),
  ]) {
    testWidgets(
      '$level: same pace for all rounds, untimed answers, review and replay',
      (tester) async {
        await start(tester, reduced: reduced, level: level);
        final pos = tester.getCenter(tiles.first);
        for (var i = 0; i < 3; i++) {
          expect(find.text('ЗАПОМНИ МАРКИ'), findsOneWidget);
          final before = printAt(tester);
          await tester.tapAt(pos);
          await tester.pump(Duration(milliseconds: seconds * 1000 - 1));
          expect(printAt(tester), before);
          await tester.pump(const Duration(milliseconds: 351));
          final after = printAt(tester);
          final target = [
            for (var n = 0; n < 4; n++)
              if (before[n] != after[n]) n,
          ].single;
          await tester.tapAt(pos);
          await tester.pump(const Duration(milliseconds: 120));
          expect(
            tester
                .widgetList<StampTile>(tiles)
                .every((t) => t.onPressed == null),
            isTrue,
          );
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text('НАЙДИ ПОДМЕНУ'), findsOneWidget);
          expect(tester.getCenter(tiles.first), pos);
          await tester.pump(const Duration(minutes: 2));
          expect(printAt(tester), after);
          final wrong = i == 1;
          await tester.tap(tiles.at(wrong ? (target + 1) % 4 : target));
          await tester.tap(tiles.at(target));
          await tester.pumpAndSettle();
          expect(find.text(wrong ? 'ПОДМЕНА ЗДЕСЬ' : 'ВЕРНО!'), findsOneWidget);
          expect(find.text('БЫЛО'), findsOneWidget);
          expect(find.text('СТАЛО'), findsOneWidget);
          expect(printAt(tester), [before[target], after[target]]);
          final size = tester.getSize(tiles.first);
          expect(tester.getSize(tiles.last), size);
          expect(size.width, size.height);
          if (i < 2) {
            await tester.tap(
              find.text(i == 0 ? 'Второй раунд' : 'Третий раунд'),
            );
            await tester.pump();
          }
        }
        expect(find.text('С ПЕРВОГО РАЗА: 2 ИЗ 3'), findsOneWidget);
        await tester.tap(find.text('Сыграть ещё раз'));
        await tester.pump();
        expect(find.text('01 / 03'), findsOneWidget);
        expect(find.text('ЗАПОМНИ МАРКИ'), findsOneWidget);
        await tester.pump(Duration(seconds: seconds - 1));
        expect(find.text('ЗАПОМНИ МАРКИ'), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        expect(
          tester.widgetList<StampTile>(tiles).every((t) => t.onPressed != null),
          isTrue,
        );
        await tester.tap(find.byTooltip('На обложку'));
        await tester.pumpAndSettle();
        expect(find.text('Начать'), findsOneWidget);
      },
    );
  }

  testWidgets('Background time never consumes the memorisation interval', (
    tester,
  ) async {
    await start(tester);
    await tester.pump(const Duration(seconds: 5));
    final before = printAt(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(minutes: 5));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1900));
    expect(printAt(tester), before);
    await tester.pump(const Duration(seconds: 1));
    expect(printAt(tester), isNot(before));
    expect(
      tester.widgetList<StampTile>(tiles).every((t) => t.onPressed != null),
      isTrue,
    );
  });
}
