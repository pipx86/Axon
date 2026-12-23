import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';

bool get mobileWeb =>
    kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android);

/// Shift the print, never the hit target. Keyboard focus receives the hover cue.
Widget inkMovement(
  BuildContext context,
  Set<WidgetState> states,
  Widget? child,
) {
  final down = states.contains(WidgetState.pressed);
  final over =
      states.contains(WidgetState.hovered) ||
      states.contains(WidgetState.focused);
  if (mobileWeb || MediaQuery.disableAnimationsOf(context)) return child!;
  return TweenAnimationBuilder<double>(
    tween: Tween(
      end: down
          ? 1
          : over
          ? -1
          : 0,
    ),
    duration: Duration(milliseconds: down ? 65 : 155),
    curve: Curves.easeOutCubic,
    builder: (_, amount, content) => Transform.translate(
      offset: Offset(0, 2 * amount),
      // Full-width rows have no horizontal bleed. Only compress on press.
      child: Transform.scale(
        scale: amount > 0 ? 1 - amount * .025 : 1,
        child: content,
      ),
    ),
    child: child,
  );
}
