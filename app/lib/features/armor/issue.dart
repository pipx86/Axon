import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/journal.dart';
import '../../design/palette.dart';
import 'armor.dart';
import 'artwork.dart';

class ArmorIssue extends StatelessWidget {
  const ArmorIssue({super.key, required this.controller});

  final ArmorController controller;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller,
    builder: (context, state, _) {
      final cover = state.step == IssueStep.cover;
      final background = switch (state.step) {
        IssueStep.cover => InkColors.blue,
        IssueStep.choice => InkColors.cream,
        IssueStep.reveal => InkColors.orange,
      };
      return PopScope(
        canPop: cover,
        onPopInvokedWithResult: (popped, result) {
          if (!popped) controller.back();
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: cover ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: const Color(0xFFD6D3CA),
            body: LayoutBuilder(
              builder: (context, bounds) {
                final wide = bounds.maxWidth >= 500;
                final width = wide
                    ? (bounds.maxHeight * .52).clamp(340.0, 440.0)
                    : math.min(bounds.maxWidth, 440.0);
                return Center(
                  child: Container(
                    width: width,
                    height: bounds.maxHeight,
                    decoration: BoxDecoration(
                      color: background,
                      boxShadow: wide
                          ? const [
                              BoxShadow(
                                color: Color(0x2917170F),
                                blurRadius: 60,
                              ),
                            ]
                          : null,
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        SafeArea(
                          child: DefaultTextStyle(
                            style: TextStyle(
                              fontFamily: 'Onest',
                              color: cover ? InkColors.cream : InkColors.ink,
                              fontSize: (width * .0415).clamp(15.0, 18.0),
                              height: 1.33,
                            ),
                            child: _Page(
                              key: ValueKey(state.step),
                              state: state,
                              controller: controller,
                            ),
                          ),
                        ),
                        const IgnorePointer(
                          child: ExcludeSemantics(
                            child: Image(
                              image: AssetImage('assets/grain.png'),
                              repeat: ImageRepeat.repeat,
                              fit: BoxFit.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
    },
  );
}

class _Page extends StatelessWidget {
  const _Page({super.key, required this.state, required this.controller});

  final ArmorState state;
  final ArmorController controller;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final width = bounds.maxWidth;
      final short = bounds.maxHeight / width < 1.95;
      final inset = width * .057;
      final vertical = short ? 13.0 : inset;
      final gap = short ? 10.0 : 15.0;
      final cover = state.step == IssueStep.cover;
      final reveal = state.step == IssueStep.reveal;
      final headlineSize = width * (short ? .128 : .143);
      final progress = state.progress;
      final zone = state.zone;

      return SingleChildScrollView(
        primary: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: bounds.maxHeight),
          child: IntrinsicHeight(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                inset,
                cover ? vertical : vertical * .55,
                inset,
                vertical,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (cover) ...[
                    Masthead.cover(width: width),
                    SizedBox(height: gap),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        const Caption('Ловушки мышления'),
                        Caption(switch (progress) {
                          Progress.fresh => '2 мин',
                          Progress.saving => 'Сохранение…',
                          Progress.completed => 'Пройдено',
                          Progress.readFailed => 'Прогресс недоступен',
                          Progress.writeFailed => 'Прогресс не сохранён',
                        }),
                      ],
                    ),
                    SizedBox(height: gap * .75),
                    Headline('Куда\nпоставить\nброню?', headlineSize),
                    Expanded(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: width * .59),
                        child: OverflowBox(
                          minWidth: width,
                          maxWidth: width,
                          child: const ExcludeSemantics(child: CoverArt()),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(right: width * .055),
                      child: Text(
                        'Самолёты вернулись с пробоинами. У тебя есть броня только для одной зоны.',
                        style: TextStyle(
                          fontSize: (width * .0445).clamp(15.0, 19.0),
                        ),
                      ),
                    ),
                    SizedBox(height: gap),
                    IssueAction(
                      zone != null
                          ? 'Продолжить расследование'
                          : progress == Progress.completed
                          ? 'Пройти ещё раз'
                          : 'Начать расследование',
                      controller.start,
                      light: true,
                    ),
                  ] else ...[
                    Masthead.inside(
                      width: width,
                      back: controller.back,
                      reveal: reveal,
                    ),
                    SizedBox(height: gap),
                    if (!reveal) ...[
                      Headline('Что будем\nзащищать?', width * .107),
                      SizedBox(height: gap),
                      const Text(
                        'Точки — попадания на вернувшихся самолётах. Все зоны обстреливали одинаково часто. Нажми на одну из них.',
                      ),
                      Expanded(
                        child: Container(
                          constraints: BoxConstraints(minHeight: width * .53),
                          alignment: Alignment.center,
                          child: Semantics(
                            image: true,
                            label: 'На крыльях много пробоин, на корпусе несколько, на моторах нет. Зону можно выбрать кнопками под схемой.',
                            child: SizedBox(
                              width: double.infinity,
                              height: width * .68,
                              child: PlaneDiagram(
                                selected: zone,
                                onSelect: controller.select,
                              ),
                            ),
                          ),
                        ),
                      ),
                      _Options(selected: zone, select: controller.select),
                      SizedBox(height: gap * .7),
                      IssueAction(
                        'Проверить версию',
                        zone == null ? null : controller.check,
                      ),
                    ] else ...[
                      Caption(zone!.verdict),
                      SizedBox(height: gap * .6),
                      Headline(
                        'А кто не\nвернулся?',
                        width * (short ? .107 : .12),
                      ),
                      Expanded(
                        child: Container(
                          constraints: BoxConstraints(minHeight: width * .4),
                          alignment: Alignment.center,
                          child: Semantics(
                            image: true,
                            label: 'Пять самолётов вернулись. Три пустых силуэта обозначают тех, о ком у нас нет данных.',
                            child: SizedBox(
                              width: double.infinity,
                              height: width * (short ? .46 : .56),
                              child: const FleetArt(),
                            ),
                          ),
                        ),
                      ),
                      const Text(
                        'Ошибка выжившего',
                        style: TextStyle(
                          fontSize: 24,
                          height: 1.12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.7,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(zone.explanation),
                      SizedBox(height: gap),
                      const Divider(
                        color: InkColors.ink,
                        height: 2,
                        thickness: 1.5,
                      ),
                      SizedBox(height: gap),
                      const Text(
                        'Когда видишь только успешные примеры, спроси: кто не попал в выборку?',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          height: 1.17,
                          letterSpacing: -.5,
                        ),
                      ),
                      SizedBox(height: gap),
                      IssueAction('Вернуться на обложку', controller.finish),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _Options extends StatelessWidget {
  const _Options({required this.selected, required this.select});

  final Zone? selected;
  final ValueChanged<Zone> select;

  @override
  Widget build(BuildContext context) {
    Widget button(Zone zone) {
      final active = selected == zone;
      return Semantics(
        selected: active,
        child: OutlinedButton(
          onPressed: () => select(zone),
          style: OutlinedButton.styleFrom(
            textStyle: const TextStyle(
              fontFamily: 'Onest',
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
            foregroundColor: active ? InkColors.cream : InkColors.ink,
            backgroundColor: active ? InkColors.ink : Colors.transparent,
            side: const BorderSide(color: InkColors.ink, width: 1.5),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          child: Text(zone.label, textAlign: TextAlign.center),
        ),
      );
    }

    if (MediaQuery.textScalerOf(context).scale(14) > 18) {
      return Column(spacing: 6, children: Zone.values.map(button).toList());
    }
    return Row(
      spacing: 6,
      children: [for (final zone in Zone.values) Expanded(child: button(zone))],
    );
  }
}
