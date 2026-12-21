import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'palette.dart';

/// One tiny repeating tile per ink and screen angle. Draw the silhouette with
/// this paint instead of submitting a cloud of points behind a curved clip.
Paint halftone({
  Color ink = InkColors.ink,
  double diameter = 2,
  double pitch = 4,
  double angle = 0,
  Offset origin = Offset.zero,
  bool staggered = false,
}) {
  const side = 16;
  final height = staggered ? side * 2 : side;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final dot = Paint()..color = ink;
  final radius = side * diameter / (2 * pitch);
  canvas.drawCircle(const Offset(8, 8), radius, dot);
  if (staggered) {
    canvas.drawCircle(const Offset(0, 24), radius, dot);
    canvas.drawCircle(const Offset(16, 24), radius, dot);
  }
  final tile = recorder.endRecording();
  final image = tile.toImageSync(side, height);
  tile.dispose();
  final transform = Matrix4.identity()
    ..translateByDouble(origin.dx, origin.dy, 0, 1)
    ..rotateZ(angle)
    ..scaleByDouble(pitch / side, pitch / side, 1, 1)
    ..translateByDouble(-8, -8, 0, 1);
  final shader = ui.ImageShader(
    image,
    TileMode.repeated,
    TileMode.repeated,
    transform.storage,
    filterQuality: FilterQuality.low,
  );
  image.dispose();
  return Paint()..shader = shader;
}
