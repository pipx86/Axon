import 'package:material_ui/material_ui.dart';

import '../training/exercise.dart';
import 'journal.dart';
import 'palette.dart';
import 'paper.dart';

class AnswerOption extends StatelessWidget {
  const AnswerOption({
    super.key,
    required this.index,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final int index;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    inMutuallyExclusiveGroup: true,
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? context.inks.paper : context.inks.text,
        backgroundColor: selected ? context.inks.text : Colors.transparent,
        textStyle: const TextStyle(
          fontFamily: 'Onest',
          fontWeight: FontWeight.w700,
          fontSize: 16,
          letterSpacing: -.3,
          height: 1.2,
        ),
        minimumSize: const Size.fromHeight(48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        side: BorderSide(color: context.inks.text, width: 1.5),
        animationDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 160),
      ),
      child: Row(
        children: [
          Text(
            'АБВГ'[index],
            style: TextStyle(
              fontFamily: 'IBM Plex Mono',
              color: selected ? context.inks.paper : context.inks.link,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(label)),
          SizedBox(
            width: 25,
            child: selected
                ? Icon(Icons.check, size: 19, color: context.inks.paper)
                : null,
          ),
        ],
      ),
    ),
  );
}

class ExerciseSheet extends StatelessWidget {
  const ExerciseSheet({
    super.key,
    required this.session,
    required this.title,
    required this.child,
    this.action,
    this.status,
    this.background = InkColors.cream,
  });

  final ExerciseSession session;
  final String title;
  final Widget child;
  final Widget? action;
  final String? status;
  final Color background;

  @override
  Widget build(BuildContext context) => Paper(
    background: background,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final width = bounds.maxWidth;
        final gap = bounds.maxHeight < 710 ? 10.0 : 16.0;
        final ink = DefaultTextStyle.of(context).style.color!;
        final track = session.track;
        return CustomScrollView(
          key: ValueKey((title, status, background)),
          primary: false,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(width * .052, 6, width * .052, gap),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Выйти из задания',
                          onPressed: session.onExit,
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft,
                          color: ink,
                          icon: const Icon(Icons.close),
                        ),
                        Expanded(
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 4,
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              Caption(
                                '${session.daily ? '0${track.index + 1}/03 · ' : ''}${track.label}',
                              ),
                              if (status != null) Caption(status!),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Divider(height: 1.5, thickness: 1.5, color: ink),
                    SizedBox(height: gap),
                    Headline(title, width * .096),
                    SizedBox(height: gap),
                    child,
                  ],
                ),
              ),
            ),
            if (action != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      width * .052,
                      0,
                      width * .052,
                      gap + 4,
                    ),
                    child: action,
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
