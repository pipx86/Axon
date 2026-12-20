import 'package:axon/features/armor/armor.dart';
import 'package:axon/features/focus/album.dart';
import 'package:axon/features/memory/scene.dart';
import 'package:axon/journal/practice.dart';
import 'package:axon/progress/progress_store.dart';
import 'package:axon/training/exercise.dart';
import 'package:axon/training/journal_log.dart';
import 'package:axon/training/run.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Local implements JournalStore, ProgressStore {
  String? saved;
  bool completed = false;

  @override
  Future<void> eraseLog() async {
    saved = null;
    completed = false;
  }

  @override
  Future<String?> readLog() async => saved;
  @override
  Future<void> writeLog(String data) async {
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
      final album = generateAlbum(seed: day, level: 1);
      for (final round in album) {
        await click('Показать копию');
        await press(
          tester,
          find.bySemanticsLabel(
            'Марка ${round.target + 1}. ${round.replacement.description}',
          ),
        );
        await click(round == album.last ? 'Дальше: память' : 'Следующий лист');
      }
      await log.saved;
      expect(log.edition(day).correct, 3);
      await click('Закрыть кадр');
      log = JournalLog(storage);
      await log.restore();
      await enter();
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
      await click('Итоги дня');
      await log.saved;
      expect(find.text('6/7'), findsOneWidget);
      expect(find.text('86%'), findsOneWidget);
      expect(log.edition(day).attempts.last.score.correct, 0);
      expect(log.streak(day), 1);
      expect(storage.completed, isTrue);
      final restored = JournalLog(storage);
      await restored.restore();
      expect(restored.edition(day).complete, isTrue);
      expect(restored.edition(day + 1).attempts, isEmpty);
      expect(restored.firstCase(day + 1), isFalse);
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
          home: PracticePage(
            initial: Track.logic,
            armor: ArmorController(disk),
            log: log,
            day: 20001,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await press(tester, find.text('Средне'));
      await press(tester, find.byTooltip('Следующее дело'));
      await press(tester, find.text('Начать: логика'));
      await press(tester, find.text('На втором посту'));
      await press(tester, find.text('Проверить версию'));
      await press(tester, find.text('Завершить тренировку'));
      expect(find.text('100%'), findsOneWidget);
      expect(log.edition(20001).attempts, isEmpty);
      expect(disk.saved, isNull);
    },
  );
}
