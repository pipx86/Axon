import 'package:material_ui/material_ui.dart';

abstract final class InkColors {
  static const blue = Color(0xFF193ED3);
  static const cream = Color(0xFFFFF6DD);
  static const orange = Color(0xFFFF6236);
  static const ink = Color(0xFF131822);
}

// Only the surrounding paper changes. Printed clues keep the four original inks.
enum EditionInks {
  day(
    InkColors.cream,
    InkColors.ink,
    InkColors.blue,
    InkColors.blue,
    InkColors.orange,
  ),
  night(
    Color(0xFF161D2C),
    Color(0xFFF6EBD1),
    Color(0xFFA2BCFF),
    Color(0xFF182F70),
    Color(0xFF492821),
  );

  const EditionInks(this.paper, this.text, this.link, this.cover, this.reveal);
  final Color paper, text, link, cover, reveal;

  Color get line => text.withValues(alpha: .38);
  Color get margin =>
      this == day ? const Color(0xFFD6D3CA) : const Color(0xFF0C101A);
}

extension JournalPalette on BuildContext {
  EditionInks get inks => Theme.of(this).brightness == Brightness.dark
      ? EditionInks.night
      : EditionInks.day;
}
