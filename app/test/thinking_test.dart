import 'dart:async';

import 'package:axon/features/thinking/fact_check.dart';
import 'package:axon/features/thinking/opponent.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> start(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    // Do not share a cached Future across the widget tests' fake clocks.
    addTearDown(() => rootBundle.evict('assets/debates.json'));
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(home: page));
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, String label) async {
    final button = find.text(label);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Fact check accepts a sound claim, explains a wrong choice and counts only confirmed versions',
    (tester) async {
      await start(tester, const FactCheck());
      Future<void> choose(String text) => press(tester, text);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await choose('Вывод верный: 80 больше 27.');
      await choose('Нужно сравнить доли.');
      expect(find.textContaining('90%'), findsNothing);
      await choose('Проверить версию');
      expect(find.textContaining('90%'), findsOneWidget);
      await choose('Следующий пример');
      await choose('Всё верно: плюс и минус сократятся.');
      await choose('Проверить версию');
      expect(find.textContaining('от разных сумм'), findsOneWidget);
      expect(find.textContaining('960 ₽'), findsOneWidget);
      await choose('Следующий пример');
      await choose('Здесь вывод верный.');
      await choose('Проверить версию');
      expect(find.textContaining('обязательно'), findsOneWidget);
      await choose('Следующий пример');
      await choose('Группы могли отличаться ещё до чтения.');
      await choose('Проверить версию');
      expect(find.text('ВЕРНЫХ РЕШЕНИЙ: 3 ИЗ 4'), findsOneWidget);
    },
  );

  testWidgets(
    'Changing position clears the argument; editorial path never sends anything',
    (tester) async {
      await start(
        tester,
        Opponent(ask: (_, _, _) => fail('Unexpected model request')),
      );
      Future<void> choose(String text) => press(tester, text);
      await choose('Отменить будильник?');
      await choose('Перенести уроки');
      await choose('Ребята смогут дольше спать.');
      await choose('Оставить как есть');
      expect(find.text('Отправить довод ИИ'), findsNothing);
      await choose('После уроков останется время на секции.');
      await choose('Вопрос редакции');
      expect(find.textContaining('позже ложиться'), findsNothing);
      expect(find.textContaining('секции тоже'), findsOneWidget);
      await choose('Нужны ещё данные');
      expect(find.textContaining('две пробные недели'), findsOneWidget);
      await choose('К темам');
      expect(find.text('Книга без финала?'), findsOneWidget);
    },
  );

  testWidgets(
    'Only a deliberate request asks once; a model question never replaces the local reasoning step',
    (tester) async {
      final pending = Completer<String>();
      final requests = <(int, int, int)>[];
      await start(
        tester,
        Opponent(
          ask: (topic, side, reason) {
            requests.add((topic, side, reason));
            return pending.future;
          },
        ),
      );
      Future<void> choose(String text) => press(tester, text);
      await choose('Книга без финала?');
      await choose('По главе в день');
      await choose('Интрига заставит вернуться.');
      expect(requests, isEmpty);
      await choose('Отправить довод ИИ');
      expect(find.text('Отправить довод ИИ'), findsNothing);
      pending.complete('Чем проверишь свою догадку?');
      await tester.pumpAndSettle();
      expect(find.text('Чем проверишь свою догадку?'), findsOneWidget);
      await choose('Меняю позицию');
      expect(find.textContaining('двум случайно'), findsOneWidget);
      expect(requests, [(2, 1, 0)]);
    },
  );

  testWidgets(
    'Quota error does not send an automatic retry or pass off a local question as AI',
    (tester) async {
      var calls = 0;
      await start(
        tester,
        Opponent(
          ask: (_, _, _) async {
            calls++;
            throw StateError('Лимит исчерпан');
          },
        ),
      );
      Future<void> choose(String text) => press(tester, text);
      await choose('Кому отдать площадь?');
      await choose('Разбить сквер');
      await choose('У входа в библиотеку станет тише.');
      await choose('Отправить довод ИИ');
      expect(find.text('Лимит исчерпан'), findsOneWidget);
      expect(find.textContaining('соседней улице'), findsNothing);
      await choose('Вопрос редакции');
      expect(find.textContaining('соседней улице'), findsOneWidget);
      expect(find.text('ВОПРОС ИИ'), findsNothing);
      expect(calls, 1);
    },
  );
}
