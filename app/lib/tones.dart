import 'package:flutter/material.dart';

import 'state.dart';

/// Tones are the hardest part of Chinese, so they are the visual language of
/// the whole app: every tone has one colour and one contour, everywhere.
List<Color> get toneColors => app.dark ? _darkTones : lightTones;

const _darkTones = [
  Color(0xFFA9B4E0),
  Color(0xFF7FB0FF),
  Color(0xFF5FD494),
  Color(0xFFF2AE49),
  Color(0xFFFF8A80),
];

const lightTones = [
  Color(0xFF5B6585), // neutral
  Color(0xFF2563C9), // 1 high and flat
  Color(0xFF1B7F4F), // 2 rising
  Color(0xFFA86400), // 3 dipping
  Color(0xFFCF3A3A), // 4 falling
];

const _marks = {
  'a': 'āáǎà', 'e': 'ēéěè', 'i': 'īíǐì',
  'o': 'ōóǒò', 'u': 'ūúǔù', 'ü': 'ǖǘǚǜ',
};

/// 0 = neutral, 1–4 = the four tones.
int toneOf(String syllable) {
  for (final m in _marks.values) {
    for (var i = 0; i < 4; i++) {
      if (syllable.contains(m[i])) return i + 1;
    }
  }
  return 0;
}

String stripTone(String syllable) {
  var s = syllable;
  _marks.forEach((base, m) {
    for (var i = 0; i < 4; i++) {
      s = s.replaceAll(m[i], base);
    }
  });
  return s;
}

/// Puts a tone mark on the right vowel: a or e first, then the o of "ou",
/// otherwise the last vowel.
String withTone(String syllable, int tone) {
  final s = stripTone(syllable);
  if (tone == 0) return s;
  var at = s.indexOf('a');
  if (at < 0) at = s.indexOf('e');
  if (at < 0) at = s.indexOf('ou');
  if (at < 0) at = s.lastIndexOf(RegExp('[iouü]'));
  if (at < 0) return s;
  return s.replaceRange(at, at + 1, _marks[s[at]]![tone - 1]);
}

class _TonePainter extends CustomPainter {
  _TonePainter(this.tone, this.color, this.width);
  final int tone;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final w = size.width, h = size.height, m = width / 2;
    final top = m, bottom = h - m;
    final path = Path();
    switch (tone) {
      case 1:
        path
          ..moveTo(m, top)
          ..lineTo(w - m, top);
      case 2:
        path
          ..moveTo(m, h * .6)
          ..quadraticBezierTo(w * .55, h * .55, w - m, top);
      case 3:
        path
          ..moveTo(m, h * .4)
          ..cubicTo(w * .25, bottom, w * .55, bottom + h * .1, w - m, h * .25);
      case 4:
        path
          ..moveTo(m, top)
          ..quadraticBezierTo(w * .5, h * .2, w - m, bottom);
      default:
        canvas.drawCircle(Offset(w / 2, h / 2), width * .8, Paint()..color = color);
        return;
    }
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_TonePainter old) =>
      old.tone != tone || old.color != color || old.width != width;
}

/// The pitch line of one syllable.
class ToneLine extends StatelessWidget {
  const ToneLine(this.tone, {super.key, this.size = const Size(36, 18), this.color, this.width = 3.5});
  final int tone;
  final Size size;
  final Color? color;
  final double width;

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: size, painter: _TonePainter(tone, color ?? toneColors[tone], width));
}

/// Pinyin with the pitch line above each syllable.
class PinyinTones extends StatelessWidget {
  const PinyinTones(this.syllables, {super.key, this.fontSize = 18, this.align = WrapAlignment.center});
  final WrapAlignment align;
  final List<String> syllables;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: align,
        spacing: fontSize * .7,
        runSpacing: 8,
        children: [
          for (final s in syllables)
            Column(mainAxisSize: MainAxisSize.min, children: [
              ToneLine(toneOf(s), size: Size(fontSize * 1.9, fontSize * .9), width: fontSize * .18),
              SizedBox(height: fontSize * .25),
              Text(s,
                  style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w700,
                      color: toneColors[toneOf(s)])),
            ]),
        ],
      );
}
