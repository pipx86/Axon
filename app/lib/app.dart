import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'design/palette.dart';
import 'design/opening.dart';
import 'design/motion.dart';
import 'features/armor/armor.dart';
import 'journal/home.dart';
import 'training/journal_log.dart';

class AxonApp extends StatelessWidget {
  const AxonApp({super.key, required this.armor, required this.log});

  final ArmorController armor;
  final JournalLog log;

  @override
  Widget build(BuildContext context) {
    final cover = JournalHome(armor: armor, log: log);
    return MaterialApp(
      title: 'Axon — Журнал на каждый день',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Onest',
        visualDensity: VisualDensity.standard,
        materialTapTargetSize: MaterialTapTargetSize.padded,
        colorScheme: ColorScheme.fromSeed(seedColor: InkColors.blue),
        outlinedButtonTheme: const OutlinedButtonThemeData(
          style: ButtonStyle(foregroundBuilder: inkMovement),
        ),
        textButtonTheme: const TextButtonThemeData(
          style: ButtonStyle(foregroundBuilder: inkMovement),
        ),
        iconButtonTheme: const IconButtonThemeData(
          style: ButtonStyle(foregroundBuilder: inkMovement),
        ),
        scaffoldBackgroundColor: InkColors.blue,
      ),
      // On the web the loading sheet already owns the entrance transition.
      home: kIsWeb ? cover : Opening(child: cover),
    );
  }
}
