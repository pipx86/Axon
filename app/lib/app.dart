import 'package:material_ui/material_ui.dart';

import 'design/palette.dart';
import 'features/armor/armor.dart';
import 'features/armor/issue.dart';

class AxonApp extends StatelessWidget {
  const AxonApp({super.key, required this.controller});

  final ArmorController controller;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Axon — Куда поставить броню?',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Onest',
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      colorScheme: ColorScheme.fromSeed(seedColor: InkColors.blue),
      scaffoldBackgroundColor: InkColors.blue,
    ),
    home: ArmorIssue(controller: controller),
  );
}
