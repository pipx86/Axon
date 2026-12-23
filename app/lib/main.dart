import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'design/preferences.dart';
import 'features/armor/armor.dart';
import 'features/focus/stamp_art.dart';
import 'journal/cover_art.dart';
import 'progress/progress_store.dart';
import 'training/journal_log.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final font in ['Onest', 'Oswald', 'IBMPlexMono']) {
      final text = await rootBundle.loadString('assets/fonts/$font-OFL.txt');
      yield LicenseEntryWithLineBreaks([font], text);
    }
    yield LicenseEntryWithLineBreaks(const [
      'Звуки и музыка',
    ], await rootBundle.loadString('assets/sounds/CC0.txt'));
  });
  final store = LocalProgressStore();
  final controller = ArmorController(store);
  final log = JournalLog(store);
  await Future.wait([
    controller.restore(),
    log.restore(),
    ReaderOptions.restore(),
    if (kIsWeb) StampArt.loadSheet(),
    if (kIsWeb) PostBackdrop.load(),
  ]);
  runApp(AxonApp(armor: controller, log: log));
}
