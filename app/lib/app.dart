import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'design/palette.dart';
import 'design/preferences.dart';
import 'design/opening.dart';
import 'design/motion.dart';
import 'features/armor/armor.dart';
import 'journal/home.dart';
import 'training/journal_log.dart';

// WebKit otherwise composites two full Flutter pages throughout a push or pop.
// Native apps keep the platform transition and its interactive back gesture.
class _PageCut extends PageTransitionsBuilder {
  const _PageCut();

  @override
  Duration get transitionDuration => Duration.zero;
  @override
  Duration get reverseTransitionDuration => Duration.zero;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}

// WebKit can leave the preceding WebGL buffer on screen when the new page
// has no running animation. Present the retained page on the next vsync.
// No rebuild, second route, or continuous idle ticker.
class _PagePresentation extends NavigatorObserver {
  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      if (!topRoute.isCurrent) return;
      binding.scheduleFrameCallback((_) {
        if (topRoute.isCurrent) binding.scheduleFrame();
      });
    });
  }
}

class _PhoneScroll extends MaterialScrollBehavior {
  const _PhoneScroll();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();
}

class AxonApp extends StatelessWidget {
  const AxonApp({super.key, required this.armor, required this.log});

  final ArmorController armor;
  final JournalLog log;

  @override
  Widget build(BuildContext context) {
    final cover = JournalHome(armor: armor, log: log);
    return JournalShell(
      title: 'Axon — Журнал на каждый день',
      home: kIsWeb ? cover : Opening(child: cover),
    );
  }
}

// Every entry point needs the WebKit frame handoff, including standalone trials.
class JournalShell extends StatelessWidget {
  const JournalShell({super.key, required this.title, required this.home});

  final String title;
  final Widget home;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ReaderOptions.night,
      builder: (context, night, child) => MaterialApp(
        title: title,
        themeAnimationDuration: Duration.zero,
        debugShowCheckedModeBanner: false,
        scrollBehavior: mobileWeb ? const _PhoneScroll() : null,
        navigatorObservers: [if (kIsWeb) _PagePresentation()],
        theme: ThemeData(
          splashFactory: mobileWeb ? NoSplash.splashFactory : null,
          pageTransitionsTheme: mobileWeb
              ? const PageTransitionsTheme(
                  builders: {
                    TargetPlatform.iOS: _PageCut(),
                    TargetPlatform.android: _PageCut(),
                  },
                )
              : null,
          fontFamily: 'Onest',
          visualDensity: VisualDensity.standard,
          materialTapTargetSize: MaterialTapTargetSize.padded,
          colorScheme: ColorScheme.fromSeed(
            seedColor: InkColors.blue,
            brightness: night ? Brightness.dark : Brightness.light,
          ),
          outlinedButtonTheme: const OutlinedButtonThemeData(
            style: ButtonStyle(foregroundBuilder: inkMovement),
          ),
          textButtonTheme: const TextButtonThemeData(
            style: ButtonStyle(foregroundBuilder: inkMovement),
          ),
          iconButtonTheme: const IconButtonThemeData(
            style: ButtonStyle(foregroundBuilder: inkMovement),
          ),
          scaffoldBackgroundColor: night
              ? EditionInks.night.cover
              : InkColors.blue,
        ),
        home: child,
      ),
      child: home,
    );
  }
}
