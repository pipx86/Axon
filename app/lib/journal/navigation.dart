import 'package:material_ui/material_ui.dart';

import '../design/motion.dart';
import '../design/palette.dart';
import '../design/sound.dart';

enum JournalSection {
  today('Сегодня'),
  practice('Практика'),
  album('Альбом'),
  progress('Прогресс');

  const JournalSection(this.label);
  final String label;
}

// The journal has one local history entry for all sections beyond the cover.
void returnToJournal(BuildContext context) =>
    Navigator.of(context)
        .popUntil((route) => route.isFirst && !route.willHandlePopInternally);

class JournalTabs extends StatelessWidget {
  const JournalTabs({super.key, required this.current, required this.onSelect});

  final JournalSection current;
  final ValueChanged<JournalSection> onSelect;

  @override
  Widget build(BuildContext context) {
    const tabs = JournalSection.values;
    final still = mobileWeb || MediaQuery.disableAnimationsOf(context);
    return Material(
      color: context.inks.paper,
      animationDuration: Duration.zero,
      child: SafeArea(
        top: false,
        child: Stack(
          children: [
            Divider(height: 2, thickness: 1.5, color: context.inks.text),
            Row(
              children: [
                for (final section in tabs)
                  Expanded(child: _tab(section, context.inks)),
              ],
            ),
            IgnorePointer(
              child: AnimatedAlign(
                duration: still
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment(
                  2 * current.index / (tabs.length - 1) - 1,
                  -1,
                ),
                heightFactor: 1,
                child: FractionallySizedBox(
                  widthFactor: 1 / tabs.length,
                  child: const Center(
                    heightFactor: 1,
                    child: SizedBox(
                      width: 40,
                      height: 4,
                      child: ColoredBox(color: InkColors.orange),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tab(JournalSection section, EditionInks inks) {
    final active = section == current;
    return Semantics(
      selected: active,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: InkWell(
        onTap: () {
          if (!active) JournalSound.leaf.play();
          onSelect(section);
        },
        hoverColor: inks.link.withValues(alpha: .08),
        focusColor: inks.link.withValues(alpha: .16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 9, 4, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomPaint(
                size: const Size(30, 26),
                painter: _SectionPrint(section, active, inks),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 20,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    section.label,
                    style: TextStyle(
                      fontFamily: 'Onest',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.3,
                      height: 1.15,
                      color: active ? inks.link : inks.text,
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

/// Four small two-ink cuts: a spread, a deck, a perforated stamp and a chart.
class _SectionPrint extends CustomPainter {
  const _SectionPrint(this.section, this.active, this.inks);
  final EditionInks inks;
  final JournalSection section;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = active ? inks.link : inks.text;
    final accent = active ? InkColors.orange : ink;
    final pen = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.9;
    final fill = Paint()..color = active ? ink : inks.paper;
    switch (section) {
      case JournalSection.today:
        final spread = Path()
          ..moveTo(2, 4)
          ..quadraticBezierTo(9, 2, 15, 6)
          ..quadraticBezierTo(21, 2, 28, 4)
          ..lineTo(28, 21)
          ..quadraticBezierTo(21, 19, 15, 23)
          ..quadraticBezierTo(9, 19, 2, 21)
          ..close();
        canvas.drawPath(spread, fill);
        canvas.drawPath(spread, pen);
        if (active) pen.color = inks.paper;
        canvas.drawLine(const Offset(15, 6), const Offset(15, 22), pen);
        for (final y in [9.0, 13.0]) {
          canvas.drawLine(Offset(6, y), Offset(11, y + 1), pen);
        }
        canvas.drawPath(
          Path()
            ..moveTo(19, 4)
            ..lineTo(24, 3)
            ..lineTo(24, 15)
            ..lineTo(21.5, 13)
            ..lineTo(19, 16)
            ..close(),
          fill..color = accent,
        );
      case JournalSection.practice:
        canvas.save();
        canvas.translate(12, 14);
        canvas.rotate(-.25);
        canvas.drawRRect(
          RRect.fromLTRBR(-8, -9, 7, 10, const Radius.circular(2)),
          pen,
        );
        canvas.restore();
        canvas.save();
        canvas.translate(18, 12);
        canvas.rotate(.16);
        final card = RRect.fromLTRBR(-8, -10, 8, 10, const Radius.circular(2));
        canvas.drawRRect(card, fill);
        canvas.drawRRect(card, pen);
        canvas.drawPath(
          Path()
            ..moveTo(0, -7)
            ..lineTo(2, -2)
            ..lineTo(6, 0)
            ..lineTo(2, 2)
            ..lineTo(0, 7)
            ..lineTo(-2, 2)
            ..lineTo(-6, 0)
            ..lineTo(-2, -2)
            ..close(),
          fill..color = active ? inks.paper : ink,
        );
        if (active) canvas.drawCircle(Offset.zero, 2, fill..color = accent);
        canvas.restore();
      case JournalSection.album:
        canvas.drawRect(const Rect.fromLTRB(4, 2, 26, 24), fill..color = ink);
        fill.color = inks.paper;
        for (var n = 0; n < 5; n++) {
          final p = n * 4.5;
          canvas.drawCircle(Offset(4, 4 + p), 1.25, fill);
          canvas.drawCircle(Offset(26, 4 + p), 1.25, fill);
          canvas.drawCircle(Offset(6 + p, 2), 1.25, fill);
          canvas.drawCircle(Offset(6 + p, 24), 1.25, fill);
        }
        if (!active) canvas.drawRect(const Rect.fromLTRB(7, 5, 23, 21), fill);
        canvas.drawCircle(const Offset(18, 9), 2.4, fill..color = accent);
        canvas.drawPath(
          Path()
            ..moveTo(8, 19)
            ..lineTo(13, 10)
            ..lineTo(17, 16)
            ..lineTo(20, 13)
            ..lineTo(22, 19)
            ..close(),
          fill..color = active ? inks.paper : ink,
        );
      case JournalSection.progress:
        for (var i = 0; i < 3; i++) {
          final bar = Rect.fromLTWH(4.0 + i * 8, 15.0 - i * 6, 5, 7.0 + i * 6);
          if (active) canvas.drawRect(bar, fill..color = i == 2 ? accent : ink);
          canvas.drawRect(bar, pen);
        }
    }
  }

  @override
  bool shouldRepaint(_SectionPrint oldDelegate) =>
      section != oldDelegate.section ||
      active != oldDelegate.active ||
      inks != oldDelegate.inks;
}
