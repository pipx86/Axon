import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../training/exercise.dart';

class PageLine extends StatelessWidget {
  const PageLine(this.title, {super.key, this.trailing, this.section = false});
  final String title;
  final Widget? trailing;
  final bool section;

  @override
  Widget build(BuildContext context) {
    final color = DefaultTextStyle.of(context).style.color!;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: color, width: 1.5)),
      ),
      child: Row(
        children: [
          if (section)
            const SizedBox(height: 48)
          else
            IconButton(
              tooltip: 'Назад',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              color: color,
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
            ),
          Expanded(child: Caption(title)),
          ?trailing,
        ],
      ),
    );
  }
}

class JournalChoices extends StatelessWidget {
  const JournalChoices({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final inks = context.inks;
      const gap = 6.0;
      final width =
          (bounds.maxWidth - gap * (labels.length - 1)) / labels.length;
      final stack = width < MediaQuery.textScalerOf(context).scale(14) * 6;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (index, label) in labels.indexed)
            SizedBox(
              width: stack ? bounds.maxWidth : width,
              child: Semantics(
                selected: selected == index,
                inMutuallyExclusiveGroup: true,
                child: OutlinedButton(
                  onPressed: () => onSelect(index),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    minimumSize: const Size(0, 48),
                    side: BorderSide(color: inks.text, width: 1.5),
                    backgroundColor: selected == index ? inks.text : null,
                    foregroundColor: selected == index ? inks.paper : inks.text,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  child: Text(label),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class TrackLine extends StatelessWidget {
  const TrackLine({
    super.key,
    required this.track,
    required this.label,
    required this.onTap,
    this.score,
    this.selected,
  });

  final Track track;
  final String label;
  final ExerciseScore? score;
  final bool? selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final current = onTap != null && selected == null;
    final inks = context.inks;
    final color = current || selected == true ? inks.link : inks.text;
    final result = score;
    final large = MediaQuery.textScalerOf(context).scale(16) > 20;
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: inks.line)),
        ),
        child: TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 7),
            shape: const RoundedRectangleBorder(side: BorderSide.none),
            minimumSize: const Size.fromHeight(56),
            foregroundColor: color,
            disabledForegroundColor: color,
            overlayColor: inks.link,
            textStyle: const TextStyle(fontFamily: 'Onest'),
          ),
          child: Row(
            children: [
              if (!large) ...[
                Text(
                  '0${track.index + 1}',
                  style: TextStyle(
                    fontFamily: 'Oswald',
                    height: 1,
                    fontSize: 29,
                    letterSpacing: -1.3,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(width: 16),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.label,
                      style: TextStyle(
                        fontFamily: 'IBM Plex Mono',
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        height: 1.2,
                        letterSpacing: .45,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: TextStyle(
                        fontFamily: 'Onest',
                        color: color,
                        fontSize: 17,
                        height: 1.13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (result != null)
                Semantics(
                  label:
                      'Выполнено, верно ${result.correct} из ${result.total}',
                  excludeSemantics: true,
                  child: CustomPaint(
                    foregroundPainter: const _PencilRing(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 6,
                        horizontal: 12,
                      ),
                      child: Text(
                        '${result.correct}/${result.total}',
                        style: TextStyle(
                          fontFamily: 'IBM Plex Mono',
                          fontSize: 17,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          color: inks.link,
                        ),
                      ),
                    ),
                  ),
                )
              else if (selected != null)
                Icon(
                  selected!
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: color,
                )
              else if (current)
                Icon(
                  Icons.arrow_forward,
                  color: inks.link,
                  size: 27,
                  semanticLabel: 'Текущий этап',
                )
              else
                Icon(
                  Icons.lock_outline,
                  color: inks.text,
                  size: 18,
                  semanticLabel: 'После предыдущего этапа',
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PencilRing extends CustomPainter {
  const _PencilRing();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final line = Path()
      ..moveTo(w * .69, 0)
      ..cubicTo(w * .20, -h * .03, -w * .16, h * .51, w * .13, h * .87)
      ..cubicTo(w * .36, h * 1.16, w * 1.12, h * .83, w * .96, h * .24)
      ..cubicTo(w * .88, -h * .08, w * .46, -h * .10, w * .21, h * .24);
    canvas.drawPath(
      line,
      Paint()
        ..color = InkColors.orange
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_PencilRing oldDelegate) => false;
}

class SaveNotice extends StatelessWidget {
  const SaveNotice({super.key, required this.readError, required this.onRetry});
  final bool readError;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: ColoredBox(
      color: context.inks.paper,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              readError
                  ? 'Не удалось прочитать историю. Новые результаты пока только в памяти. История не перезаписана.'
                  : 'Не удалось сохранить результат. Он доступен до закрытия приложения.',
              style: TextStyle(
                color: context.inks.text,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            if (!readError)
              TextButton(
                onPressed: onRetry,
                child: const Text('Сохранить снова'),
              ),
          ],
        ),
      ),
    ),
  );
}
