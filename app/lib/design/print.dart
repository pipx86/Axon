import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

/// The illustrated pages have a vector original if a LAN update misses a file.
Future<ui.Image?> loadPrint(String asset) async {
  try {
    final bytes = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  } on FlutterError catch (error) {
    debugPrint('Иллюстрация $asset недоступна: $error');
    return null;
  }
}
