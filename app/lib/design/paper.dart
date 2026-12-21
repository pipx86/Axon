import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'palette.dart';

/// The same physical page, including safe insets and paper, for every issue.
class Paper extends StatelessWidget {
  const Paper({super.key, required this.background, required this.child});

  final Color background;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = background == InkColors.blue || background == InkColors.ink;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFD6D3CA),
        body: LayoutBuilder(
          builder: (context, bounds) {
            final wide = bounds.maxWidth >= 500;
            final width = wide
                ? (bounds.maxHeight * .52).clamp(340.0, 440.0)
                : math.min(bounds.maxWidth, 440.0);
            return Center(
              child: Container(
                width: width,
                height: bounds.maxHeight,
                decoration: BoxDecoration(
                  boxShadow: wide
                      ? const [
                          BoxShadow(color: Color(0x2917170F), blurRadius: 60),
                        ]
                      : null,
                ),
                child: Material(
                  color: background,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      SafeArea(
                        child: DefaultTextStyle(
                          style: TextStyle(
                            fontFamily: 'Onest',
                            color: dark ? InkColors.cream : InkColors.ink,
                            fontSize: (width * .0415).clamp(15.0, 18.0),
                            height: 1.33,
                          ),
                          child: child,
                        ),
                      ),
                      // The browser composites its fixed paper texture separately.
                      if (!kIsWeb)
                        const IgnorePointer(
                          child: ExcludeSemantics(
                            child: Image(
                              image: AssetImage('assets/grain.png'),
                              repeat: ImageRepeat.repeat,
                              fit: BoxFit.none,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
