import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

// On a cold start the HTML loader can cover several already-painted Flutter frames.
Future<void> firstVisibleFrame() async {
  if (web.document.getElementById('loading') == null) return;
  final ready = Completer<void>();
  web.window.addEventListener(
    'flutter-first-frame',
    ((web.Event _) => ready.complete()).toJS,
    web.AddEventListenerOptions(once: true),
  );
  await ready.future;
}
