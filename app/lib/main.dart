import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'features/armor/armor.dart';
import 'progress/progress_store.dart';
import 'training/journal_log.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final font in ['Onest', 'Oswald', 'IBMPlexMono']) {
      final text = await rootBundle.loadString('assets/fonts/$font-OFL.txt');
      yield LicenseEntryWithLineBreaks([font], text);
    }
  });
  final store = LocalProgressStore();
  final controller = ArmorController(store);
  final log = JournalLog(store);
  await Future.wait([controller.restore(), log.restore()]);
  runApp(AxonApp(armor: controller, log: log));
}
