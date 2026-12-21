import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../training/exercise.dart';

class PageLine extends StatelessWidget {
  const PageLine(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final color = DefaultTextStyle.of(context).style.color!;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: color, width: 1.5)),
      ),
      child: Row(
        children: [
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

class TrackLine extends StatelessWidget {
  const TrackLine({
    super.key,
    required this.track,
    required this.label,
    required this.onTap,
    this.done = false,
    this.selected,
  });

  final Track track;
  final String label;
  final bool done;
  final bool? selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    selected: selected,
    child: InkWell(
      onTap: onTap,
      excludeFromSemantics: onTap == null,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: InkColors.ink)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              SizedBox(
                width: 38,
                child: done || selected == true
                    ? Icon(
                        Icons.check_circle,
                        color: InkColors.blue,
                        size: 25,
                        semanticLabel: done ? 'Выполнено' : null,
                      )
                    : Text(
                        '0${track.index + 1}',
                        style: const TextStyle(
                          fontFamily: 'Oswald',
                          fontSize: 24,
                          height: 1.08,
                          color: InkColors.blue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              Expanded(
                child: Text(
                  track.label,
                  style: TextStyle(
                    color: selected == null && onTap != null
                        ? InkColors.blue
                        : InkColors.ink,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.6,
                    fontSize: 19,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontSize: 13, height: 1.1),
                ),
              ),
              if (selected == null) ...[
                const SizedBox(width: 8),
                if (done)
                  const SizedBox(width: 20)
                else if (onTap == null)
                  const Icon(
                    Icons.lock_outline,
                    color: InkColors.ink,
                    size: 18,
                    semanticLabel: 'После предыдущего этапа',
                  )
                else
                  const Icon(
                    Icons.arrow_forward,
                    color: InkColors.blue,
                    size: 20,
                    semanticLabel: 'Текущий этап',
                  ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class SaveNotice extends StatelessWidget {
  const SaveNotice({super.key, required this.readError, required this.onRetry});
  final bool readError;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: ColoredBox(
      color: InkColors.cream,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              readError
                  ? 'Не удалось прочитать историю. Новые результаты пока только в памяти. История не перезаписана.'
                  : 'Не удалось сохранить результат. Он доступен до закрытия приложения.',
              style: const TextStyle(
                color: InkColors.ink,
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
