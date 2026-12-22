import 'dart:async';

import 'package:axon/features/armor/armor.dart';
import 'package:axon/features/armor/artwork.dart';
import 'package:axon/features/armor/issue.dart';
import 'package:axon/progress/progress_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Progress implements ProgressStore {
  bool completed = false;
  int writes = 0;
  Completer<void>? pending;

  @override
  Future<bool> hasCompleted() async => completed;

  @override
  Future<void> complete() async {
    writes++;
    await pending?.future;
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

  test(
    'A delayed save preserves a new attempt; a repeat does not double count',
    () async {
      final store = _Progress()..pending = Completer<void>();
      final controller = ArmorController(store);
      controller.start();
      controller.check();
      expect(controller.value.step, IssueStep.choice);
      controller.select(Zone.body);
      controller.check();
      final saving = controller.finish();
      await controller.finish();
      expect(controller.value.zone, isNull);
      controller.start();
      controller.select(Zone.motors);
      store.pending!.complete();
      await saving;
      expect(controller.value.zone, Zone.motors);
      expect(controller.value.step, IssueStep.choice);
      controller.check();
      await controller.finish();
      expect(store.writes, 1);
      final reopened = ArmorController(store);
      await reopened.restore();
      expect(reopened.value.progress, Progress.completed);
      expect(reopened.value.zone, isNull);
    },
  );

  test(
    'Failed storage never marks an issue complete and a replay can save',
    () async {
      final store = _Progress()..pending = Completer<void>();
      final controller = ArmorController(store);
      controller.start();
      controller.select(Zone.wings);
      controller.check();
      final saving = controller.finish();
      store.pending!.completeError(Exception('storage unavailable'));
      await saving;
      expect(controller.value.progress, Progress.writeFailed);
      expect(controller.value.step, IssueStep.cover);
      store.pending = null;
      controller.start();
      controller.select(Zone.motors);
      controller.check();
      await controller.finish();
      expect(controller.value.progress, Progress.completed);
    },
  );

  Future<void> open(
    WidgetTester tester,
    Size size,
    ArmorController controller,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(visualDensity: VisualDensity.standard),
        home: ArmorIssue(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, String label) async {
    final action = find.text(label);
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    await tester.tap(action);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Real diagram coordinates distinguish both engines, fuselage, wings and empty paper',
    (tester) async {
      final controller = ArmorController(_Progress());
      await open(tester, const Size(390, 844), controller);
      await press(tester, 'Начать расследование');
      final diagram = tester.getRect(find.byType(PlaneDiagram));
      final fitted = applyBoxFit(
        BoxFit.contain,
        const Size(370, 300),
        diagram.size,
      );
      final scale = fitted.destination.width / 370;
      Future<void> point(double x, double y, Zone? expected) async {
        await tester.tapAt(diagram.center + Offset(x, y) * scale);
        await tester.pumpAndSettle();
        expect(controller.value.zone, expected);
      }

      await point(135, 85, null);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).enabled,
        isFalse,
      );
      await point(-115, -30, Zone.wings);
      await point(-54, -44, Zone.motors);
      await point(0, -25, Zone.body);
      await point(54, -44, Zone.motors);
      await point(140, 80, Zone.motors);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await press(tester, 'Продолжить расследование');
      expect(controller.value.zone, Zone.motors);
    },
  );

  testWidgets(
    'All answers, system back, completion and replay on a short screen',
    (tester) async {
      final store = _Progress();
      await open(tester, const Size(375, 667), ArmorController(store));
      expect(find.text('ЗАДАЧА НА ЛОГИКУ'), findsOneWidget);
      expect(
        tester.getBottomLeft(find.byType(FilledButton)).dy,
        lessThanOrEqualTo(667),
      );
      await press(tester, 'Начать расследование');
      for (final zone in Zone.values) {
        expect(find.text('ЛОГИКА · ВЫБОР'), findsOneWidget);
        await press(tester, zone.label);
        await press(tester, 'Проверить версию');
        expect(find.text('ЛОГИКА · РАЗБОР'), findsOneWidget);
        expect(find.text(zone.verdict.toUpperCase()), findsOneWidget);
        expect(find.textContaining(zone.explanation), findsOneWidget);
        expect(store.completed, isFalse);
        if (zone != Zone.motors) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
      }
      await press(tester, 'Вернуться на обложку');
      expect(find.text('ПРОЙДЕНО'), findsOneWidget);
      await press(tester, 'Пройти ещё раз');
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).enabled,
        isFalse,
      );
    },
  );

  testWidgets('Safari-sized viewport keeps actions visible and touchable', (
    tester,
  ) async {
    await open(tester, const Size(390, 664), ArmorController(_Progress()));
    await press(tester, 'Начать расследование');
    expect(
      tester.getSize(find.byType(IconButton)).height,
      greaterThanOrEqualTo(48),
    );
    expect(
      tester.getSize(find.byType(OutlinedButton).first).height,
      greaterThanOrEqualTo(48),
    );
    for (final zone in Zone.values) {
      await press(tester, zone.label);
      await press(tester, 'Проверить версию');
      expect(
        tester.getBottomLeft(find.byType(FilledButton)).dy,
        lessThanOrEqualTo(664),
      );
      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();
    }
  });

  testWidgets(
    'Large text and reduced motion still allow finishing on a narrow phone',
    (tester) async {
      final dispatcher = tester.platformDispatcher;
      dispatcher.textScaleFactorTestValue = 1.8;
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(dispatcher.clearTextScaleFactorTestValue);
      addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
      await open(tester, const Size(320, 568), ArmorController(_Progress()));
      await press(tester, 'Начать расследование');
      await press(tester, 'Б. Корпус');
      await press(tester, 'Проверить версию');
      await press(tester, 'Вернуться на обложку');
      expect(find.text('ПРОЙДЕНО'), findsOneWidget);
    },
  );
}
