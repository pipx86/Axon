import 'package:material_ui/material_ui.dart';

import '../../design/journal.dart';
import '../../design/palette.dart';
import '../../design/paper.dart';
import '../../design/sound.dart';
import '../../design/wordmark.dart';
import 'album.dart';
import 'stamp_art.dart';

enum FocusPace {
  easy('Лёгкий', 7, Motif.mill, Motif.lighthouse),
  medium('Средний', 5, Motif.whale, Motif.yacht),
  hard('Сложный', 3, Motif.saturn, Motif.rocket);

  const FocusPace(this.label, this.seconds, this.left, this.right);

  final String label;
  final int seconds;
  final Motif left;
  final Motif right;

  int get level => index + 1;
  String get duration => '$seconds ${seconds == 3 ? 'секунды' : 'секунд'}';
}

class FocusLevels extends StatelessWidget {
  const FocusLevels({super.key, required this.value, required this.onChanged});

  final FocusPace value;
  final ValueChanged<FocusPace> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 10,
        runSpacing: 4,
        children: [Caption('Сложность'), Caption('На запоминание')],
      ),
      const SizedBox(height: 8),
      Divider(height: 2, thickness: 1.5, color: context.inks.text),
      for (final pace in FocusPace.values) ...[
        _option(context.inks, pace),
        Divider(height: 1, thickness: 1, color: context.inks.text),
      ],
    ],
  );

  Widget _option(EditionInks inks, FocusPace pace) {
    final active = pace == value;
    final color = active ? inks.link : inks.text;
    void select() {
      if (active) return;
      JournalSound.press.play();
      onChanged(pace);
    }

    return Semantics(
      checked: active,
      inMutuallyExclusiveGroup: true,
      label: '${pace.label}, ${pace.duration} на запоминание',
      excludeSemantics: true,
      onTap: select,
      child: InkWell(
        onTap: select,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Icon(
                active ? Icons.check_circle : Icons.radio_button_unchecked,
                color: color,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  pace.label,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  pace.duration,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontFamily: 'IBM Plex Mono',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FocusStart extends StatefulWidget {
  const FocusStart({
    super.key,
    required this.initial,
    required this.onStart,
    this.onExit,
  });

  final FocusPace initial;
  final ValueChanged<FocusPace> onStart;
  final VoidCallback? onExit;

  @override
  State<FocusStart> createState() => _FocusStartState();
}

class _FocusStartState extends State<FocusStart> {
  late FocusPace _pace = widget.initial;

  @override
  Widget build(BuildContext context) => FocusPage(
    heading: widget.onExit == null ? 'Внимание / Проба' : '01 / Внимание',
    onExit: widget.onExit,
    action: IssueAction('Начать', () => widget.onStart(_pace)),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final short = bounds.maxHeight < 515;
        final gap = short ? 10.0 : 16.0;
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Headline('Найди подмену', short ? 32 : 40),
              SizedBox(height: gap),
              const Text(
                'Запомни четыре марки. Когда они вернутся, найди изменённую. Три раунда в одном темпе.',
              ),
              SizedBox(height: gap),
              _Poster(
                pace: _pace,
                height: (bounds.maxHeight - (short ? 318 : 370)).clamp(
                  74.0,
                  bounds.maxWidth * .6,
                ),
              ),
              SizedBox(height: gap),
              FocusLevels(
                value: _pace,
                onChanged: (pace) => setState(() => _pace = pace),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _Poster extends StatelessWidget {
  const _Poster({required this.pace, required this.height});

  final FocusPace pace;
  final double height;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: ColoredBox(
          color: context.inks.cover,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                top: -height * .18,
                bottom: -height * .18,
                child: AnimatedAlign(
                  alignment: Alignment(.96 - pace.index * .9, 0),
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  child: const AspectRatio(
                    aspectRatio: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: InkColors.orange,
                      ),
                    ),
                  ),
                ),
              ),
              for (final (i, motif) in [pace.left, pace.right].indexed)
                Transform.translate(
                  offset: Offset(height * (i == 0 ? -.38 : .38), 0),
                  child: AnimatedRotation(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    turns: (i == 0 ? -1 : 1) * (.023 + .009 * pace.index),
                    child: SizedBox.square(
                      dimension: height * .92,
                      child: StampTile(
                        index: i,
                        stamp: (motif: motif, large: false, small: true),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class FocusPage extends StatelessWidget {
  const FocusPage({
    super.key,
    required this.heading,
    required this.child,
    this.onExit,
    this.exitLabel = 'Выйти из задания',
    this.action,
  });

  final String heading;
  final Widget child;
  final VoidCallback? onExit;
  final String exitLabel;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Paper(
    background: InkColors.cream,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final width = bounds.maxWidth;
        final gap = bounds.maxHeight < 650 ? 12.0 : 20.0;
        return Padding(
          padding: EdgeInsets.fromLTRB(width * .052, 6, width * .052, gap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ColorFiltered(
                    colorFilter: ColorFilter.mode(
                      context.inks.link,
                      BlendMode.srcIn,
                    ),
                    child: Wordmark(width: width * .23),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Caption(heading),
                    ),
                  ),
                  if (onExit != null)
                    IconButton(
                      tooltip: exitLabel,
                      color: context.inks.text,
                      onPressed: onExit,
                      icon: const Icon(Icons.close),
                    )
                  else
                    const SizedBox(height: 48),
                ],
              ),
              Divider(height: 2, thickness: 1.5, color: context.inks.text),
              SizedBox(height: gap),
              Expanded(child: child),
              if (action != null) ...[SizedBox(height: gap), action!],
            ],
          ),
        );
      },
    ),
  );
}

class StampTile extends StatelessWidget {
  const StampTile({
    super.key,
    required this.index,
    required this.stamp,
    this.onPressed,
  });

  final int index;
  final Stamp stamp;
  final VoidCallback? onPressed;

  static final _style =
      TextButton.styleFrom(
        padding: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(),
        foregroundColor: InkColors.blue,
      ).copyWith(
        side: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? const BorderSide(color: InkColors.blue, width: 2)
              : BorderSide.none,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final art = CustomPaint(painter: StampArt(stamp, index + 1));
    return Semantics(
      key: ValueKey(onPressed != null),
      container: true,
      excludeSemantics: true,
      image: onPressed == null,
      button: onPressed != null,
      onTap: onPressed,
      label: 'Марка ${index + 1}. ${stamp.description}',
      child: AspectRatio(
        aspectRatio: 1,
        child: onPressed == null
            ? art
            : TextButton(
                style: _style,
                onPressed: onPressed,
                child: SizedBox.expand(child: art),
              ),
      ),
    );
  }
}
