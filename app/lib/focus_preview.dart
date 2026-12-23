import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'design/preferences.dart';
import 'features/focus/stamp_art.dart';
import 'features/focus/timed_focus.dart';

// Standalone trial: no JournalLog, daily attempts or level changes.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([
    ReaderOptions.restore(),
    if (kIsWeb) StampArt.loadSheet(),
  ]);
  runApp(
    const JournalShell(
      title: 'Axon — Найди подмену',
      home: TimedFocus.preview(),
    ),
  );
}
