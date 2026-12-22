import 'package:axon/features/focus/album.dart';
import 'package:axon/features/focus/focus.dart';
import 'package:axon/features/focus/timed_focus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Twelve different pictures, one change on each sheet', () {
    for (final seed in [for (var i = 0; i < 80; i++) i, 0x7fffffff]) {
      final rounds = generateTimedAlbum(seed);
      final seen = <Motif>{};
      expect(rounds, hasLength(3));
      for (final round in rounds) {
        expect(round.original, hasLength(4));
        for (final (i, stamp) in round.original.indexed) {
          expect(seen.add(stamp.motif), isTrue);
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
    }
  });

  test('Neither the visible copy nor past positions give away a target', () {
    const samples = 10000;
    final positions = List.generate(3, (_) => <int, List<int>>{});
    final shown = List.generate(3, (_) => <Stamp, int>{});
    final hits = List.generate(3, (_) => <Stamp, int>{});
    final fine = List.filled(3, 0);
    for (var seed = 0; seed < samples; seed++) {
      var history = 0;
      for (final (i, round) in generateTimedAlbum(seed).indexed) {
        final row = positions[i].putIfAbsent(history, () => List.filled(4, 0));
        row[round.target]++;
        history = history * 4 + round.target;
        for (var j = 0; j < 4; j++) {
          final copy = round.copyAt(j);
          shown[i][copy] = (shown[i][copy] ?? 0) + 1;
        }
        final changed = round.replacement;
        hits[i][changed] = (hits[i][changed] ?? 0) + 1;
        if (changed.small != round.original[round.target].small) fine[i]++;
      }
    }

    for (var i = 0; i < 3; i++) {
      // Even picking the most frequent answer for every observed history
      // in this very sample should barely outperform a random guess.
      var guesses = 0;
      for (final row in positions[i].values) {
        guesses += row.reduce((a, b) => a > b ? a : b);
      }
      expect(guesses / samples, lessThanOrEqualTo(.28));
      expect(shown[i], hasLength(Motif.values.length * 4));
      for (final entry in shown[i].entries) {
        final rate = (hits[i][entry.key] ?? 0) / entry.value;
        expect(rate, closeTo(.25, .10), reason: 'Round $i, ${entry.key}');
      }
      for (final motif in Motif.values) {
        final count = hits[i].entries
            .where((e) => e.key.motif == motif)
            .fold(0, (n, entry) => n + entry.value);
        expect(count / samples, closeTo(1 / Motif.values.length, .02));
      }
      expect(fine[i], inExclusiveRange(0, samples));
      if (i > 0) expect(fine[i], greaterThan(fine[i - 1]));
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
          expect(find.text('БЫЛО'), findsNothing);
          expect(find.text('СТАЛО'), findsNothing);
          final wrong = i == 1;
          await tester.tap(tiles.at(wrong ? (target + 1) % 4 : target));
          await tester.tap(tiles.at(target));
          await tester.pumpAndSettle();
          expect(find.text(wrong ? 'ПОДМЕНА ЗДЕСЬ' : 'ВЕРНО!'), findsOneWidget);
          expect(find.text('БЫЛО'), findsOneWidget);
          expect(find.text('СТАЛО'), findsOneWidget);
          expect(printAt(tester), [after[target]]);
          final frame = tester.getRect(tiles);
          expect(frame.width, frame.height);
          await tester.ensureVisible(tiles);
          await tester.pumpAndSettle();
          final aligned = tester.getRect(tiles);
          await tester.tap(tiles);
          await tester.pumpAndSettle();
          expect(printAt(tester), [before[target]]);
          expect(tester.getRect(tiles), aligned);
          for (final copy in [true, false]) {
            final button = find.text(copy ? 'СТАЛО' : 'БЫЛО');
            await tester.ensureVisible(button);
            await tester.pumpAndSettle();
            await tester.tap(button);
            await tester.pumpAndSettle();
            expect(printAt(tester), [copy ? after[target] : before[target]]);
          }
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
