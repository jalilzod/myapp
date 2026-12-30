import 'package:flutter/material.dart';

import '../content.dart';
import '../exercises.dart';
import '../fun.dart';
import '../state.dart';
import '../theme.dart';
import '../tones.dart';
import 'learn.dart';
import 'runner.dart';
import 'tone_check.dart';
import 'writing.dart';

/// Find any word by characters, by pinyin without tones, or by meaning.
class DictionaryScreen extends StatefulWidget {
  const DictionaryScreen({super.key});
  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  String query = '';
  int level = 0; // 0 = all
  bool saved = false;

  String _plain(String s) => stripTone(s.toLowerCase()).replaceAll(' ', '').replaceAll('ü', 'v');

  List<Word> get _found {
    final q = query.trim().toLowerCase(), py = _plain(query);
    int rank(Word w) {
      if (w.id == q || _plain(w.pinyin) == py) return 0;
      if (w.id.startsWith(q) || _plain(w.pinyin).startsWith(py)) return 1;
      return 2;
    }

    final list = app.content.words.values.where((w) {
      if (level != 0 && w.level != level) return false;
      if (saved && !app.favourites.contains(w.id)) return false;
      return q.isEmpty ||
          w.id.contains(q) ||
          (py.isNotEmpty && _plain(w.pinyin).startsWith(py)) ||
          app.tr(w.t).toLowerCase().contains(q);
    }).toList();
    if (q.isNotEmpty) list.sort((a, b) => rank(a) - rank(b));
    return list;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(app.t('dictionary'), style: h2)),
        body: ListenableBuilder(
          listenable: app,
          builder: (context, _) {
            final list = _found;
            return Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                child: TextField(
                  onChanged: (v) => setState(() => query = v),
                  autocorrect: false,
                  textInputAction: TextInputAction.search,
                  style: body.copyWith(fontSize: 17),
                  decoration: InputDecoration(
                      hintText: app.t('search_hint'), prefixIcon: Icon(Icons.search_rounded, color: brand)),
                ),
              ),
              PillBar(children: [
                Pill(app.t('all'), on: level == 0 && !saved, onTap: () => setState(() {
                      level = 0;
                      saved = false;
                    })),
                Pill(app.t('favourites'), on: saved, onTap: () => setState(() => saved = !saved)),
                for (final l in app.content.levels)
                  Pill(hskName(l), on: level == l, onTap: () => setState(() => level = level == l ? 0 : l)),
              ]),
              const SizedBox(height: 6),
              if (saved && list.length >= 4)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
                  child: SizedBox(
                    width: double.infinity,
                    child: BigButton(app.t('practice'),
                        onPressed: () => push(
                            context,
                            Runner(
                                title: app.t('favourites'),
                                kind: 'review',
                                ref: 'review',
                                make: () => ExMaker(1).review((_found..shuffle()).take(15).toList())))),
                  ),
                ),
              Expanded(
                child: list.isEmpty
                    ? Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(30),
                          child: Column(children: [
                            const Cub('oops', size: 150),
                            const SizedBox(height: 12),
                            Text(app.t(saved && query.isEmpty ? 'no_favourites' : 'not_found'),
                                style: body, textAlign: TextAlign.center),
                          ]),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        itemCount: list.length,
                        itemBuilder: (_, i) => WordRow(list[i], key: ValueKey(list[i].id))),
              ),
            ]);
          },
        ),
      );
}

class WordPage extends StatelessWidget {
  const WordPage(this.word, {super.key});
  final Word word;

  @override
  Widget build(BuildContext context) {
    final chars = word.id.split('').toSet().toList();
    final sentences = [
      for (final u in app.content.units) ...u.sentences,
      for (final g in app.content.grammar) ...g.examples,
    ].where((s) => s.zh.any((t) => t.replaceAll(RegExp('[，。？！]'), '') == word.id)).take(6).toList();
    final box = app.words[word.id]?.box ?? 0;
    return Scaffold(
      appBar: AppBar(actions: [
        ListenableBuilder(
          listenable: app,
          builder: (_, __) {
            final on = app.favourites.contains(word.id);
            return IconButton(
              tooltip: app.t('favourites'),
              iconSize: 30,
              onPressed: () => app.toggleFavourite(word.id),
              icon: Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: accent),
            );
          },
        ),
        const SizedBox(width: 8),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 32), children: [
        Press(
          face: brand,
          edge: brandDeep,
          depth: 7,
          radius: 30,
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          onTap: () => app.voice.say(word.id),
          child: Column(children: [
            FittedBox(child: Text(word.id, style: hanzi(96, color: onBrand))),
            const SizedBox(height: 6),
            Icon(Icons.volume_up_rounded, color: onBrand, size: 30),
          ]),
        ),
        const SizedBox(height: 18),
        PinyinTones(word.py, fontSize: 24),
        const SizedBox(height: 14),
        if (word.py.length <= 4 && word.py.any((p) => toneOf(p) > 0)) ...[
          QuietButton(app.t('tone_check'),
              icon: Icons.mic_rounded, onPressed: () => push(context, ToneCheck(only: ToSay.word(word)))),
          const SizedBox(height: 14),
        ],
        Text(app.tr(word.t), style: h1.copyWith(fontSize: 24), textAlign: TextAlign.center),
        const SizedBox(height: 6),
        for (final l in word.t.keys.where((k) => k != app.lang))
          Text(word.t[l]!, style: soft, textAlign: TextAlign.center),
        const SizedBox(height: 18),
        Row(children: [
          Text(hskName(word.level), style: soft.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(width: 12),
          Expanded(child: Semantics(label: app.t('memory'), child: Bar(box / 6))),
          const SizedBox(width: 12),
          Text(app.t('memory'), style: soft.copyWith(fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 26),
        Text(app.t('stroke_order'), style: h2),
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 12, children: [for (final c in chars) StrokePlayer(c)]),
        const SizedBox(height: 14),
        QuietButton(app.t('write_chars'),
            icon: Icons.draw_rounded, onPressed: () => push(context, WritingScreen(chars: chars, ref: 'write'))),
        if (sentences.isNotEmpty) ...[
          const SizedBox(height: 26),
          Text(app.t('examples'), style: h2),
          const SizedBox(height: 10),
          for (final s in sentences) SentenceRow(s),
        ],
      ]),
    );
  }
}

/// Writes one character by itself, stroke after stroke. Tap to see it again.
class StrokePlayer extends StatefulWidget {
  const StrokePlayer(this.char, {super.key});
  final String char;
  @override
  State<StrokePlayer> createState() => _StrokePlayerState();
}

class _StrokePlayerState extends State<StrokePlayer> with SingleTickerProviderStateMixin {
  late final AnimationController c;
  Glyph? glyph;

  @override
  void initState() {
    super.initState();
    c = AnimationController(vsync: this); // made here, because the page can close before the strokes are loaded
    app.content.loadStrokes([widget.char]).then((_) {
      if (!mounted) return;
      setState(() => glyph = app.content.glyph(widget.char));
      final g = glyph;
      if (g == null) return;
      c.duration = Duration(milliseconds: 620 * g.strokes.length);
      c.forward();
    });
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Panel(
        padding: EdgeInsets.zero,
        onTap: glyph == null ? null : () => c.forward(from: 0),
        child: SizedBox(
          width: 104,
          height: 104,
          child: glyph == null
              ? Center(child: Text(widget.char, style: hanzi(64)))
              : CustomPaint(painter: _PlayPainter(c, glyph!, ink, ghost)),
        ),
      );
}

class _PlayPainter extends CustomPainter {
  _PlayPainter(this.t, this.glyph, this.done, this.todo) : super(repaint: t);
  final Animation<double> t;
  final Glyph glyph;
  final Color done, todo;

  @override
  void paint(Canvas canvas, Size size) {
    final n = glyph.strokes.length, at = t.value * n;
    for (var i = 0; i < n; i++) {
      final outline = strokePath(glyph.strokes[i], size.width);
      canvas.drawPath(outline, Paint()..color = i + 1 <= at ? done : todo);
    }
    final i = at.floor();
    if (i >= n) return;
    // The stroke being written: a wide line that runs along its middle, cut to its shape.
    final pts = [for (final p in glyph.medians[i]) glyphPoint(p, size.width)];
    final middle = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      middle.lineTo(p.dx, p.dy);
    }
    canvas
      ..save()
      ..clipPath(strokePath(glyph.strokes[i], size.width));
    for (final m in middle.computeMetrics()) {
      canvas.drawPath(
          m.extractPath(0, m.length * (at - i)),
          Paint()
            ..color = done
            ..style = PaintingStyle.stroke
            ..strokeWidth = size.width * .2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PlayPainter old) => old.done != done || old.glyph != glyph;
}
