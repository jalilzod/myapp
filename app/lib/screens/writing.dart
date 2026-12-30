import 'dart:math';

import 'package:flutter/material.dart';

import '../content.dart';
import '../state.dart';
import '../theme.dart';
import 'runner.dart';

/// Draws characters stroke by stroke. The stroke data uses a 1024 grid with
/// the y axis pointing up from a baseline at 900.
Path strokePath(String svg, double side) {
  final k = side / 1024;
  final p = Path();
  final tokens = RegExp(r'[MLQCZ]|-?\d+(?:\.\d+)?').allMatches(svg).map((m) => m[0]!).toList();
  var i = 0;
  double x() => double.parse(tokens[i++]) * k;
  double y() => (900 - double.parse(tokens[i++])) * k;
  var cmd = '';
  while (i < tokens.length) {
    if (RegExp('[MLQCZ]').hasMatch(tokens[i])) cmd = tokens[i++];
    switch (cmd) {
      case 'M':
        p.moveTo(x(), y());
        cmd = 'L';
      case 'L':
        p.lineTo(x(), y());
      case 'Q':
        p.quadraticBezierTo(x(), y(), x(), y());
      case 'C':
        p.cubicTo(x(), y(), x(), y(), x(), y());
      default:
        p.close();
    }
  }
  return p;
}

/// A point of the 1024 grid on a square of [side] pixels.
Offset glyphPoint(Offset p, double side) =>
    Offset(p.dx * side / 1024, (900 - p.dy) * side / 1024);

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.doneStrokes, this.trace, this.hint);
  final Glyph glyph;
  final int doneStrokes;
  final List<Offset> trace;
  final bool hint;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.width;
    final grid = Paint()
      ..color = line
      ..strokeWidth = 1;
    canvas.drawLine(Offset(side / 2, 0), Offset(side / 2, side), grid);
    canvas.drawLine(Offset(0, side / 2), Offset(side, side / 2), grid);
    for (var i = 0; i < glyph.strokes.length; i++) {
      final color = i < doneStrokes
          ? ink
          : i == doneStrokes && hint
              ? flame
              : ghost;
      canvas.drawPath(strokePath(glyph.strokes[i], side), Paint()..color = color);
    }
    if (hint && doneStrokes < glyph.medians.length) {
      final s = glyphPoint(glyph.medians[doneStrokes].first, side);
      canvas.drawCircle(s, 9, Paint()..color = wrong);
    }
    if (trace.length > 1) {
      final p = Path()..moveTo(trace.first.dx, trace.first.dy);
      for (final o in trace.skip(1)) {
        p.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(
          p,
          Paint()
            ..color = brand
            ..strokeWidth = side * .035
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..style = PaintingStyle.stroke);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => true;
}

class WritingScreen extends StatefulWidget {
  const WritingScreen({super.key, required this.chars, required this.ref});
  final List<String> chars;
  final String ref;
  @override
  State<WritingScreen> createState() => _WritingScreenState();
}

class _WritingScreenState extends State<WritingScreen> {
  List<String> chars = [];
  int at = 0, stroke = 0, misses = 0, slips = 0, correct = 0;
  List<Offset> trace = [];
  bool ready = false, finished = false;

  @override
  void initState() {
    super.initState();
    app.content.loadStrokes(widget.chars).then((_) {
      if (!mounted) return;
      setState(() {
        chars = widget.chars.where((c) => app.content.glyph(c) != null).take(20).toList();
        ready = true;
      });
      if (chars.isNotEmpty) app.voice.say(chars[0]);
    });
  }

  Glyph get glyph => app.content.glyph(chars[at])!;
  bool get charDone => stroke >= glyph.strokes.length;

  /// Same start, same end and close to the centre line all the way.
  bool _matches(List<Offset> drawn, List<Offset> median, double side) {
    final target = [for (final p in median) glyphPoint(p, side)];
    final near = side * .17;
    if ((drawn.first - target.first).distance > near * 1.25) return false;
    if ((drawn.last - target.last).distance > near * 1.25) return false;
    var sum = 0.0;
    for (final d in drawn) {
      var best = double.infinity;
      for (var i = 0; i < target.length - 1; i++) {
        best = min(best, _toSegment(d, target[i], target[i + 1]));
      }
      sum += best;
    }
    return sum / drawn.length < near * .6;
  }

  double _toSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final len = ab.distanceSquared;
    if (len == 0) return (p - a).distance;
    final t = (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / len).clamp(0.0, 1.0);
    return (p - (a + ab * t)).distance;
  }

  void _end(double side) {
    final drawn = trace;
    setState(() => trace = []);
    if (drawn.length < 2 || charDone) return;
    if (_matches(drawn, glyph.medians[stroke], side)) {
      setState(() {
        stroke++;
        misses = 0;
        if (charDone && slips <= 1) correct++;
      });
    } else {
      setState(() {
        misses++;
        slips++;
      });
    }
  }

  Future<void> _next() async {
    if (at + 1 < chars.length) {
      setState(() {
        at++;
        stroke = misses = slips = 0;
      });
      app.voice.say(chars[at]);
      return;
    }
    setState(() => finished = true);
    await app.finish('game', widget.ref, correct, chars.length);
  }

  @override
  Widget build(BuildContext context) {
    if (!ready) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (chars.isEmpty) return Scaffold(appBar: AppBar(), body: Center(child: Text(app.t('nothing_here'))));
    if (finished) return ResultScreen(correct: correct, total: chars.length);
    final side = min(MediaQuery.sizeOf(context).width - 40, 380.0);
    final word = app.content.words[chars[at]];
    return Scaffold(
      appBar: AppBar(title: Text('${at + 1} / ${chars.length}')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (word != null)
                Flexible(child: Text('${word.pinyin}  ${app.tr(word.t)}', style: h2, textAlign: TextAlign.center)),
              SpeakButton(chars[at]),
            ]),
            const SizedBox(height: 12),
            Container(
              width: side,
              height: side,
              decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: line, width: 1.5)),
              child: GestureDetector(
                onPanStart: (d) => setState(() => trace = [d.localPosition]),
                onPanUpdate: (d) => setState(() => trace = [...trace, d.localPosition]),
                onPanEnd: (_) => _end(side),
                child: CustomPaint(
                    size: Size(side, side),
                    painter: _GlyphPainter(glyph, stroke, trace, stroke == 0 || misses >= 2)),
              ),
            ),
            const SizedBox(height: 14),
            Text(charDone ? app.t('correct') : app.t(misses > 0 ? 'write_retry' : 'write_help'),
                style: body, textAlign: TextAlign.center),
            const Spacer(),
            Row(children: [
              Expanded(
                  child: QuietButton(app.t('again'), onPressed: () => setState(() => stroke = misses = 0))),
              const SizedBox(width: 12),
              Expanded(
                  child: BigButton(app.t('next'), onPressed: charDone ? _next : null)),
            ]),
            const SizedBox(height: 12),
          ]),
        ),
      ),
    );
  }
}
