import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'first_frame.dart' if (dart.library.js_interop) 'first_frame_web.dart';
import 'palette.dart';
import 'wordmark.dart';

/// The opening sheet belongs to the home route, not to the navigation history.
class Opening extends StatefulWidget {
  const Opening({super.key, required this.child});
  final Widget child;

  @override
  State<Opening> createState() => _OpeningState();
}

class _OpeningState extends State<Opening> with SingleTickerProviderStateMixin {
  late final _animation =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1190),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) setState(() => _open = true);
      });
  late final _bounce = _animation.drive(
    CurveTween(curve: const Interval(0, .66)),
  );
  late final _slide = Tween(begin: Offset.zero, end: const Offset(0, -1))
      .animate(
        _animation.drive(
          CurveTween(
            curve: const Interval(.60, 1, curve: Curves.easeInOutCubic),
          ),
        ),
      );
  bool _open = false;

  @override
  void initState() {
    super.initState();
    firstVisibleFrame().then((_) {
      if (mounted && !_open) _animation.forward();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_open) return;
    if (MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      _animation.stop();
      _open = true;
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ExcludeFocus(
        excluding: !_open,
        child: ExcludeSemantics(excluding: !_open, child: widget.child),
      ),
      if (!_open)
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _animation.value = 1,
          child: SlideTransition(
            position: _slide,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: InkColors.blue,
                border: Border(
                  bottom: BorderSide(color: InkColors.orange, width: 7),
                ),
              ),
              child: LayoutBuilder(
                builder: (_, size) => Center(
                  child: Wordmark(
                    width: math.min(
                      260,
                      math.min(size.maxWidth * .58, size.maxHeight * .85),
                    ),
                    intro: _bounce,
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
