import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'state.dart';

/// Every colour in the app, once for light and once for dark. Blue and white
/// porcelain, a red lion cub and lantern gold. At night: deep indigo.
class Palette {
  const Palette({
    required this.ground, required this.surface, required this.ink, required this.inkSoft,
    required this.line, required this.brand, required this.brandDeep, required this.onBrand,
    required this.brandPale, required this.accent, required this.onAccent,
    required this.right, required this.rightPale, required this.wrong, required this.wrongPale,
    required this.noticePale, required this.flame, required this.ghost,
  });
  final Color ground, surface, ink, inkSoft, line, brand, brandDeep, onBrand, brandPale;
  final Color accent, onAccent, right, rightPale, wrong, wrongPale, noticePale, flame, ghost;

  static const light = Palette(
    ground: Color(0xFFF1F5FD), surface: Color(0xFFFFFFFF),
    ink: Color(0xFF141C3F), inkSoft: Color(0xFF55608A), line: Color(0xFFD5DEF4),
    brand: Color(0xFF2747C7), brandDeep: Color(0xFF1A3193), onBrand: Color(0xFFFFFFFF),
    brandPale: Color(0xFFDFE7FD), accent: Color(0xFFD93B26), onAccent: Color(0xFFFFFFFF),
    right: Color(0xFF14804A), rightPale: Color(0xFFD9F4E4),
    wrong: Color(0xFFC0282F), wrongPale: Color(0xFFFFE0DF),
    noticePale: Color(0xFFFFEFCF), flame: Color(0xFFD9731A), ghost: Color(0xFFDDE4F6),
  );

  static const dark = Palette(
    ground: Color(0xFF0B1130), surface: Color(0xFF161F4C),
    ink: Color(0xFFEEF2FF), inkSoft: Color(0xFFA9B4E0), line: Color(0xFF2C3875),
    brand: Color(0xFF7E9BFF), brandDeep: Color(0xFF4A66CC), onBrand: Color(0xFF0B1130),
    brandPale: Color(0xFF24327A), accent: Color(0xFFFF6B54), onAccent: Color(0xFF2A0906),
    right: Color(0xFF5FE0A0), rightPale: Color(0xFF143F39),
    wrong: Color(0xFFFF8F8A), wrongPale: Color(0xFF4A1F3A),
    noticePale: Color(0xFF3F3320), flame: Color(0xFFFFAA4D), ghost: Color(0xFF2A366F),
  );
}

const gold = Color(0xFFFFC24B);
const goldDeep = Color(0xFFC98612);
const night = Color(0xFF141C3F); // text on gold

Palette get _p => app.dark ? Palette.dark : Palette.light;
Color get ground => _p.ground;
Color get surface => _p.surface;
Color get ink => _p.ink;
Color get inkSoft => _p.inkSoft;
Color get line => _p.line;
Color get brand => _p.brand;
Color get brandDeep => _p.brandDeep;
Color get onBrand => _p.onBrand; // text on a brand button or panel
Color get brandPale => _p.brandPale;
Color get accent => _p.accent;
Color get onAccent => _p.onAccent;
Color get right => _p.right;
Color get rightPale => _p.rightPale;
Color get wrong => _p.wrong;
Color get wrongPale => _p.wrongPale;
Color get noticePale => _p.noticePale;
Color get flame => _p.flame;
Color get ghost => _p.ghost; // strokes not written yet

ThemeData hanoraTheme() => ThemeData(
      useMaterial3: true,
      fontFamily: 'Onest',
      brightness: app.dark ? Brightness.dark : Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Palette.light.brand,
        brightness: app.dark ? Brightness.dark : Brightness.light,
        primary: brand,
        onPrimary: onBrand,
        surface: ground,
        onSurface: ink,
      ),
      scaffoldBackgroundColor: ground,
      appBarTheme: AppBarTheme(
        backgroundColor: ground,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontFamily: 'Onest', fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          foregroundColor: ink,
          side: BorderSide(color: line, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontFamily: 'Onest', fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );

/// Chinese text. The locale matters: without it some phones draw the Japanese
/// form of a character.
TextStyle hanzi(double size, {Color? color, FontWeight weight = FontWeight.w500}) =>
    TextStyle(
        fontFamily: 'WenKai',
        fontFamilyFallback: const ['Onest'],
        fontSize: size,
        height: 1.25,
        color: color ?? ink,
        fontWeight: weight,
        locale: const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans', countryCode: 'CN'));

/// Brush lettering, only for decoration. Words to learn use [hanzi], whose
/// strokes look the way they are written by hand.
TextStyle brush(double size, {Color? color, double height = 1.1}) =>
    TextStyle(fontFamily: 'MaShan', fontSize: size, height: height, color: color ?? ink);

TextStyle get h1 => TextStyle(fontSize: 28, height: 1.15, fontWeight: FontWeight.w900, color: ink);
TextStyle get h2 => TextStyle(fontSize: 19, height: 1.25, fontWeight: FontWeight.w700, color: ink);
TextStyle get body => TextStyle(fontSize: 16, height: 1.45, fontWeight: FontWeight.w500, color: ink);
TextStyle get soft => TextStyle(fontSize: 14, height: 1.35, fontWeight: FontWeight.w500, color: inkSoft);

/// A raised block with a thick lower edge. It really goes down when pressed.
class Press extends StatefulWidget {
  const Press({super.key, required this.child, this.onTap, required this.face, required this.edge,
      this.border, this.radius = 20, this.depth = 4, this.padding = EdgeInsets.zero});
  final Widget child;
  final VoidCallback? onTap;
  final Color face, edge;
  final Color? border;
  final double radius, depth;
  final EdgeInsets padding;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool down = false;
  void _set(bool v) {
    if (widget.onTap != null && mounted) setState(() => down = v);
  }

  @override
  Widget build(BuildContext context) {
    final sunk = down && widget.onTap != null ? widget.depth - 1 : 0.0;
    final r = BorderRadius.circular(widget.radius);
    return Semantics(
      button: widget.onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                widget.onTap!();
              },
        child: Padding(
          padding: EdgeInsets.only(top: sunk),
          child: Container(
            decoration: BoxDecoration(color: widget.edge, borderRadius: r),
            padding: EdgeInsets.only(bottom: widget.depth - sunk),
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                  color: widget.face,
                  borderRadius: r,
                  border: widget.border == null ? null : Border.all(color: widget.border!, width: 1.5)),
              padding: widget.padding,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// White block used for everything that can be tapped or read as one piece.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.onTap, this.color,
      this.padding = const EdgeInsets.all(16), this.border});
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final Color? border;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Press(
      onTap: onTap,
      face: color ?? surface,
      edge: border ?? line,
      border: border ?? line,
      padding: padding,
      child: child);
}

class BigButton extends StatelessWidget {
  const BigButton(this.label, {super.key, required this.onPressed, this.color, this.textColor, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final Color? textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final off = onPressed == null;
    final face = off ? line : color ?? accent;
    final text = off ? inkSoft : textColor ?? (color == null ? onAccent : ground);
    return Press(
      onTap: onPressed,
      face: face,
      edge: off ? line : Color.lerp(face, Colors.black, .28)!,
      depth: 5,
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, color: text, size: 22), const SizedBox(width: 8)],
        Flexible(
            child: Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, height: 1.25, fontWeight: FontWeight.w700, color: text))),
      ]),
    );
  }
}

/// White button for the second choice on a screen.
class QuietButton extends StatelessWidget {
  const QuietButton(this.label, {super.key, required this.onPressed, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Panel(
        onTap: onPressed,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, color: brand, size: 22), const SizedBox(width: 8)],
          Flexible(
              child: Text(label,
                  textAlign: TextAlign.center, style: body.copyWith(fontWeight: FontWeight.w700))),
        ]),
      );
}

class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, required this.on, required this.onTap, this.onDark = false});
  final String label;
  final bool on;
  final VoidCallback onTap;
  final bool onDark; // on the night sky of the rankings

  @override
  Widget build(BuildContext context) {
    final face = on ? (onDark ? gold : brand) : (onDark ? Colors.white.withAlpha(38) : surface);
    final text = on ? (onDark ? night : onBrand) : (onDark ? Colors.white : ink);
    return Semantics(
      button: true,
      selected: on,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 42),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
              color: face,
              borderRadius: BorderRadius.circular(30),
              border: onDark || on ? null : Border.all(color: line, width: 1.5)),
          child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: text)),
        ),
      ),
    );
  }
}

/// A row of pills that scrolls sideways.
class PillBar extends StatelessWidget {
  const PillBar({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 42,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          itemCount: children.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => children[i],
        ),
      );
}

class SpeakButton extends StatelessWidget {
  const SpeakButton(this.text, {super.key, this.size = 26, this.slow = false});
  final String text;
  final double size;
  final bool slow;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: app.t(slow ? 'slow' : 'listen'),
        iconSize: size,
        color: brand,
        onPressed: () => app.voice.say(text, slow: slow),
        icon: Icon(slow ? Icons.slow_motion_video_rounded : Icons.volume_up_rounded),
      );
}

void toast(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Future<T?> push<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => page));
