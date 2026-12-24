import 'package:material_ui/material_ui.dart';

import '../../design/exercise_sheet.dart';
import '../../design/journal.dart';
import '../../design/palette.dart';
import '../../design/paper.dart';
import '../../design/sound.dart';
import '../../journal/components.dart';

class ThinkingColumn extends StatelessWidget {
  const ThinkingColumn({
    super.key,
    required this.section,
    required this.title,
    required this.children,
    this.reveal = false,
  });

  final String section;
  final String title;
  final List<Widget> children;
  final bool reveal;

  @override
  Widget build(BuildContext context) => Paper(
    background: reveal ? InkColors.orange : InkColors.cream,
    child: SingleChildScrollView(
      key: ValueKey((section, title, reveal)),
      primary: false,
      padding: const EdgeInsets.fromLTRB(21, 8, 21, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageLine(section),
          const SizedBox(height: 16),
          Headline(title, 37),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    ),
  );
}

class PullQuote extends StatelessWidget {
  const PullQuote(this.source, this.quote, {super.key});

  final String source;
  final String quote;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.inks.cover,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: InkColors.cream),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Caption(source)),
                const Icon(
                  Icons.format_quote,
                  color: InkColors.orange,
                  size: 33,
                ),
              ],
            ),
            const Divider(color: InkColors.cream, height: 14),
            Text(
              quote,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                height: 1.16,
                letterSpacing: -.4,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class Versions extends StatelessWidget {
  const Versions(this.labels, this.choice, this.select, {super.key});

  final List<String> labels;
  final int? choice;
  final ValueChanged<int> select;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, label) in labels.indexed) ...[
        const SizedBox(height: 8),
        AnswerOption(
          index: i,
          label: label,
          selected: choice == i,
          onPressed: () {
            JournalSound.answer();
            select(i);
          },
        ),
      ],
    ],
  );
}
