// Run in app/: flutter test --no-test-assets tool/render_stamps.dart (FFmpeg).
// flutter_tester supplies dart:ui and the same vector renderer as the app.
import 'dart:io';
import 'dart:ui';

import 'package:axon/features/focus/album.dart';
import 'package:axon/features/focus/stamp_art.dart';
import 'package:axon/journal/cover_art.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Render every unnumbered stamp into a distinct cell for the web',
    () async {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      final cells = <Rect>{};
      for (final motif in Motif.values) {
        for (final large in [false, true]) {
          for (final small in [false, true]) {
            final stamp = (motif: motif, large: large, small: small);
            final cell = StampArt.cell(stamp);
            expect(
              cells.add(cell),
              isTrue,
              reason: 'Overlapping variants: $stamp',
            );
            canvas.save();
            canvas.translate(cell.left, cell.top);
            StampArt(stamp, 1).paintPrint(canvas, cell.size);
            canvas.restore();
          }
        }
      }
      final picture = recorder.endRecording();
      const width = StampArt.columns * StampArt.side;
      final rows = (cells.length / StampArt.columns).ceil();
      await encode(picture, width, rows * StampArt.side, 'stamps');

      final sky = PictureRecorder();
      const PostBackdrop().paint(Canvas(sky), const Size(1308, 654));
      await encode(sky.endRecording(), 1308, 654, 'post');
    },
  );
}

Future<void> encode(Picture picture, int width, int height, String name) async {
  final image = await picture.toImage(width, height);
  picture.dispose();
  final png = await image.toByteData(format: ImageByteFormat.png);
  image.dispose();
  final temp = await Directory.systemTemp.createTemp('axon-prints-');
  try {
    final file = File('${temp.path}/$name.png');
    await file.writeAsBytes(png!.buffer.asUint8List());
    final result = await Process.run('ffmpeg', [
      '-v',
      'error',
      '-y',
      '-i',
      file.path,
      '-c:v',
      'libwebp',
      '-lossless',
      '1',
      'assets/$name.webp',
    ]);
    if (result.exitCode != 0) throw StateError(result.stderr.toString());
  } finally {
    await temp.delete(recursive: true);
  }
}
