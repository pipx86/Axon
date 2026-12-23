import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'palette.dart';

/// The same physical page, including safe insets and paper, for every issue.
class Paper extends StatelessWidget {
  const Paper({
    super.key,
    required this.background,
    required this.child,
    this.footer,
  });

  final Color background;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final inks = context.inks;
    final cover = background == InkColors.blue || background == InkColors.ink;
    final face = switch (background) {
      InkColors.blue => inks.cover,
      InkColors.orange => inks.reveal,
      InkColors.cream => inks.paper,
      _ => background,
    };
    final dark = cover || inks == EditionInks.night;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: inks.margin,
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
                  color: face,
                  animationDuration: Duration.zero,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      SafeArea(
                        bottom: footer == null,
                        child: DefaultTextStyle(
                          style: TextStyle(
                            fontFamily: 'Onest',
                            color: cover ? InkColors.cream : inks.text,
                            fontSize: (width * .0415).clamp(15.0, 18.0),
                            height: 1.33,
                          ),
                          child: footer == null
                              ? child
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(child: child),
                                    footer!,
                                  ],
                                ),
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
