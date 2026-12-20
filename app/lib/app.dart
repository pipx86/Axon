import 'package:material_ui/material_ui.dart';

import 'design/palette.dart';
import 'features/armor/armor.dart';
import 'journal/home.dart';
import 'training/journal_log.dart';

class AxonApp extends StatelessWidget {
  const AxonApp({super.key, required this.armor, required this.log});

  final ArmorController armor;
  final JournalLog log;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Axon — Журнал на каждый день',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Onest',
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      colorScheme: ColorScheme.fromSeed(seedColor: InkColors.blue),
      scaffoldBackgroundColor: InkColors.blue,
    ),
    home: JournalHome(armor: armor, log: log),
  );
}
