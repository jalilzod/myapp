import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/china.dart';
import 'screens/games.dart';
import 'screens/learn.dart';
import 'screens/me.dart';
import 'screens/onboarding.dart';
import 'screens/ranks.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await app.init();
  runApp(const HanoraApp());
}

class HanoraApp extends StatefulWidget {
  const HanoraApp({super.key});
  @override
  State<HanoraApp> createState() => _HanoraAppState();
}

class _HanoraAppState extends State<HanoraApp> {
  bool dark = app.dark;

  @override
  void initState() {
    super.initState();
    app.addListener(_onChange);
  }

  @override
  void dispose() {
    app.removeListener(_onChange);
    super.dispose();
  }

  /// Colours are read while drawing, so a change of mode redraws every open
  /// page. Nothing is lost: a lesson in progress stays where it is.
  void _onChange() {
    if (dark == app.dark) return;
    setState(() => dark = app.dark);
    void redraw(Element e) {
      e.markNeedsBuild();
      e.visitChildren(redraw);
    }

    (context as Element).visitChildren(redraw);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => app.touched(), // study time counts only while someone is active
        child: MaterialApp(
          title: 'Hanora',
          debugShowCheckedModeBanner: false,
          theme: hanoraTheme(),
          // Clock and battery icons stay readable on both backgrounds.
          builder: (_, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
            child: child!,
          ),
          home: ListenableBuilder(
            listenable: app,
            builder: (_, __) => app.onboarded ? const Shell() : const Onboarding(),
          ),
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (_, __) => _build());

  Widget _build() {
    // The language is in the key, so changing it redraws every tab.
    final page = switch (tab) {
      0 => LearnScreen(key: ValueKey('learn${app.lang}')),
      1 => GamesScreen(key: ValueKey('games${app.lang}')),
      2 => ChinaScreen(key: ValueKey('china${app.lang}')),
      3 => RanksScreen(key: ValueKey('ranks${app.lang}')),
      _ => MeScreen(key: ValueKey('me${app.lang}')),
    };
    return Scaffold(body: page, bottomNavigationBar: _bar(context));
  }

  Widget _bar(BuildContext context) {
    const icons = ['学', '玩', '华', '榜', '我'];
    const keys = ['learn', 'games', 'china', 'ranks', 'me'];
    return Container(
      decoration: BoxDecoration(color: surface, border: Border(top: BorderSide(color: line, width: 1.5))),
      child: SafeArea(
        top: false,
        child: Row(children: [
          for (var i = 0; i < 5; i++)
            Expanded(
              child: Semantics(
                selected: tab == i,
                button: true,
                label: app.t(keys[i]),
                excludeSemantics: true,
                onTap: () => setState(() => tab = i),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => tab = i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutBack,
                        width: tab == i ? 56 : 44,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: tab == i ? brand : surface, borderRadius: BorderRadius.circular(14)),
                        child: Badge(
                          isLabelVisible: i == 1 && app.news > 0,
                          backgroundColor: accent,
                          smallSize: 9,
                          child: Text(icons[i], style: brush(25, color: tab == i ? onBrand : inkSoft)),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(app.t(keys[i]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.w700, color: tab == i ? brand : inkSoft)),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
