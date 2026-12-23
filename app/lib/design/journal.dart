import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'palette.dart';
import 'sound.dart';
import 'wordmark.dart';

class Caption extends StatelessWidget {
  const Caption(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontFamily: 'IBM Plex Mono',
      fontSize: 12,
      fontWeight: FontWeight.w700,
      height: 1.2,
      letterSpacing: .5,
    ),
  );
}

class Headline extends StatelessWidget {
  const Headline(this.text, this.size, {super.key});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
        fontFamily: 'Oswald',
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: -.05 * size,
        height: 1.02,
      ),
    ),
  );
}

class Masthead extends StatelessWidget {
  const Masthead.cover({super.key, required this.width, required this.daily})
    : back = null,
      reveal = false;

  const Masthead.inside({
    super.key,
    required this.width,
    required this.back,
    required this.reveal,
  }) : daily = false;

  final double width;
  final bool daily;
  final VoidCallback? back;
  final bool reveal;

  @override
  Widget build(BuildContext context) {
    final color = DefaultTextStyle.of(context).style.color!;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: color, width: 1.5)),
      ),
      child: back == null
          ? Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Wordmark(width: width * .28),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Caption(daily ? '03/03 · Логика' : 'Выпуск № 01'),
                  ),
                  if (Navigator.canPop(context))
                    IconButton(
                      tooltip: 'В журнал',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: InkColors.cream),
                    ),
                ],
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: reveal ? 'К выбору' : 'На обложку',
                  onPressed: back,
                  color: color,
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                  icon: const Icon(Icons.arrow_back),
                ),
                Flexible(
                  child: Caption(reveal ? 'Логика · Разбор' : 'Логика · Выбор'),
                ),
                Semantics(
                  label: reveal ? 'Шаг 2 из 2' : 'Шаг 1 из 2',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: width * .07,
                        height: 6,
                        child: ColoredBox(color: color),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        width: width * .07,
                        height: 6,
                        decoration: BoxDecoration(
                          border: Border.all(color: color, width: 1.5),
                          color: reveal ? color : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class IssueAction extends StatelessWidget {
  const IssueAction(
    this.label,
    this.onPressed, {
    super.key,
    this.light = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool light;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      foregroundBuilder: (context, states, child) {
        final down = states.contains(WidgetState.pressed);
        final active =
            states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused);
        final still = mobileWeb || MediaQuery.disableAnimationsOf(context);
        return TweenAnimationBuilder<double>(
          tween: Tween(
            end: still
                ? 0
                : down
                ? -1
                : active
                ? 1
                : 0,
          ),
          duration: Duration(milliseconds: down ? 75 : 170),
          curve: Curves.easeOutCubic,
          builder: (_, amount, label) => Transform.translate(
            offset: Offset(0, amount < 0 ? -2 * amount : 0),
            child: Row(
              children: [
                Expanded(child: label!),
                const SizedBox(width: 8),
                Transform.translate(
                  offset: Offset(5 * amount, 0),
                  child: const Icon(Icons.arrow_forward, size: 23),
                ),
              ],
            ),
          ),
          child: child,
        );
      },
      backgroundColor: light ? InkColors.cream : context.inks.text,
      foregroundColor: light ? InkColors.ink : context.inks.paper,
      disabledBackgroundColor: context.inks.text.withValues(alpha: .42),
      disabledForegroundColor: context.inks.paper,
      textStyle: const TextStyle(
        fontFamily: 'Onest',
        fontWeight: FontWeight.w700,
        fontSize: 17,
        height: 1.2,
        letterSpacing: -.5,
      ),
      minimumSize: const Size.fromHeight(56),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    onPressed: onPressed == null
        ? null
        : () {
            JournalSound.leaf.play();
            onPressed!();
          },
    child: Text(label),
  );
}
