import 'dart:math';

import 'package:flutter/material.dart';

import 'content.dart';
import 'fun.dart';
import 'state.dart';
import 'theme.dart';
import 'tones.dart';

enum ExType { intro, hear, meaning, character, tone, sentenceHear, sentenceRead, blank, order, idiom, mistake }

class Ex {
  Ex(this.type, {this.word, this.sentence, this.article, this.say, this.options = const [], this.answer = 0, this.gap = -1});
  final ExType type;
  final Word? word;
  final Sentence? sentence;
  final Article? article;
  final String? say; // when there is no word, sentence or article
  final List<String> options;
  final int answer;
  final int gap;
  bool get scored => type != ExType.intro;
  bool get listening => type == ExType.hear || type == ExType.sentenceHear || type == ExType.tone;
}

/// Builds questions from the content, so every new word gets every kind of exercise.
class ExMaker {
  ExMaker(this.level);
  final int level;
  final _r = Random();

  String _gist(String s) => s.split(RegExp('[,;(]')).first.trim().toLowerCase();

  Ex _choice(ExType type, String correct, List<String> others,
      {Word? word, Sentence? sentence, String? say, int gap = -1}) {
    final options = [correct, ...others]..shuffle(_r);
    return Ex(type,
        word: word, sentence: sentence, say: say, options: options, answer: options.indexOf(correct), gap: gap);
  }

  /// Three wrong words that can't also be right: other meaning, other sound.
  List<Word> _others(Word w) {
    var all = app.content.wordsUpTo(max(level, w.level));
    // The topics of HSK 7–9 are full of near synonyms, so there the wrong words
    // come from other topics. Below that they come from the same topic first.
    final near = <Word>[];
    if (w.level >= 7) {
      all = [for (final o in all) if (o.level == w.level && o.unit != w.unit) o];
    } else {
      near
        ..addAll(all.where((o) => o.unit == w.unit))
        ..shuffle(_r);
    }
    final pool = near.followedBy([for (var i = 0; i < 300; i++) all[_r.nextInt(all.length)]]);
    final gists = {_gist(app.tr(w.t))};
    final sounds = {w.pinyin};
    final out = <Word>[];
    for (final o in pool) {
      if (out.length == 3) break;
      if (o.id == w.id || sounds.contains(o.pinyin)) continue;
      if (!gists.add(_gist(app.tr(o.t)))) continue;
      sounds.add(o.pinyin);
      out.add(o);
    }
    return out;
  }

  Ex hear(Word w) =>
      _choice(ExType.hear, app.tr(w.t), [for (final o in _others(w)) app.tr(o.t)], word: w);
  Ex meaning(Word w) =>
      _choice(ExType.meaning, app.tr(w.t), [for (final o in _others(w)) app.tr(o.t)], word: w);
  Ex character(Word w) =>
      _choice(ExType.character, w.id, [for (final o in _others(w)) o.id], word: w);

  /// Only words that sound the way they are written. 你好 is spoken ní hǎo and
  /// 一起 yì qǐ, so asking for their dictionary tone by ear would be unfair.
  bool canTone(Word w) {
    final tones = w.py.map(toneOf).toList();
    if (tones.every((t) => t == 0)) return false;
    if (w.id.length > 1 && (w.id.contains('一') || w.id.contains('不'))) return false;
    for (var i = 0; i + 1 < tones.length; i++) {
      if (tones[i] == 3 && tones[i + 1] == 3) return false;
    }
    return true;
  }

  Ex tone(Word w) {
    final wrongOnes = <String>{};
    for (var tries = 0; wrongOnes.length < 3 && tries < 100; tries++) {
      final s = [
        for (final p in w.py)
          toneOf(p) == 0 || _r.nextInt(3) == 0 ? p : withTone(p, 1 + _r.nextInt(4))
      ].join(' ');
      if (s != w.pinyin) wrongOnes.add(s);
    }
    return _choice(ExType.tone, w.pinyin, wrongOnes.toList(), word: w);
  }

  List<String> _otherSentences(Sentence s) {
    final pool = app.content.sentencesUpTo(max(level, s.level))..shuffle(_r);
    final mine = app.tr(s.t);
    return pool.map((x) => app.tr(x.t)).where((x) => x != mine).toSet().take(3).toList();
  }

  Ex sentenceHear(Sentence s) =>
      _choice(ExType.sentenceHear, app.tr(s.t), _otherSentences(s), sentence: s);
  Ex sentenceRead(Sentence s) =>
      _choice(ExType.sentenceRead, app.tr(s.t), _otherSentences(s), sentence: s);
  Ex order(Sentence s) => Ex(ExType.order, sentence: s);

  /// Hides one word of a sentence. Null when no word there is worth asking.
  Ex? blank(Sentence s) {
    final spots = [
      for (var i = 0; i < s.zh.length; i++)
        if (s.zh[i].length > 1 && app.content.words.containsKey(s.zh[i])) i
    ];
    if (spots.isEmpty) return null;
    final gap = spots[_r.nextInt(spots.length)];
    final w = app.content.words[s.zh[gap]]!;
    // Wrong options come from other topics, so they don't fit by accident.
    final pool = app.content.wordsUpTo(max(level, s.level))
        .where((o) => o.unit != w.unit && o.id.length == w.id.length && !s.zh.contains(o.id))
        .toList()
      ..shuffle(_r);
    return _choice(ExType.blank, w.id, [for (final o in pool.take(3)) o.id], sentence: s, gap: gap);
  }

  /// One short lesson: meet a word, use it at once, then mix everything.
  List<Ex> lesson(Unit u, int part) {
    final ws = u.lessonWords(part);
    final out = <Ex>[];
    for (var i = 0; i < ws.length; i++) {
      out.add(Ex(ExType.intro, word: ws[i]));
      out.add(i.isEven ? hear(ws[i]) : meaning(ws[i]));
    }
    final mix = <Ex>[
      for (final w in ws) character(w),
      for (final w in ws.where(canTone).take(3)) tone(w),
    ]..shuffle(_r);
    out.addAll(mix);
    if (u.sentences.isNotEmpty) {
      final s = u.sentences[part % u.sentences.length];
      out.add(sentenceHear(s));
      out.add(order(s));
    }
    return out;
  }

  /// Meaning first, then find the four characters.
  List<Ex> idioms() {
    final all = app.content.articles.where((a) => a.section == 'chengyu').toList()..shuffle(_r);
    return [
      for (final a in all.take(8))
        () {
          final options = [a.zh, for (final o in all.where((o) => o.id != a.id).take(3)) o.zh]..shuffle(_r);
          return Ex(ExType.idiom, article: a, options: options, answer: options.indexOf(a.zh));
        }()
    ];
  }

  List<Ex> review(List<Word> ws) => [
        for (final w in ws)
          switch (_r.nextInt(canTone(w) ? 4 : 3)) {
            0 => hear(w),
            1 => meaning(w),
            2 => character(w),
            _ => tone(w),
          }
      ];

  List<Ex> grammarQuiz(Grammar g) {
    final spot = [
      if (g.mistake.length == 2) _choice(ExType.mistake, g.mistake[1], [g.mistake[0]], say: g.mistake[1])
    ];
    return [
      ...spot,
      for (final s in g.examples) sentenceRead(s),
      for (final s in g.examples) order(s),
      for (final s in g.examples) sentenceHear(s),
    ];
  }

  /// Practice test: listening first, then reading, like the real exam.
  List<Ex> exam() {
    final ws = app.content.wordsUpTo(level)..shuffle(_r);
    final ss = app.content.sentencesUpTo(level)..shuffle(_r);
    final blanks = <Ex>[];
    for (final s in ss.skip(16)) {
      final b = blank(s);
      if (b != null) blanks.add(b);
      if (blanks.length == 6) break;
    }
    return [
      for (final w in ws.take(8)) hear(w),
      for (final s in ss.take(7)) sentenceHear(s),
      for (final w in ws.skip(8).take(5)) meaning(w),
      ...blanks,
      for (final s in ss.skip(8).take(4)) sentenceRead(s),
    ];
  }
}

/// Shows one question. Calls [onAnswer] once.
class ExView extends StatefulWidget {
  const ExView(this.ex, {super.key, required this.onAnswer, this.reveal = true});
  final Ex ex;
  final void Function(bool ok) onAnswer;
  final bool reveal; // false in a test: don't show right or wrong
  @override
  State<ExView> createState() => _ExViewState();
}

class _ExViewState extends State<ExView> {
  int? picked;
  final List<int> built = [];
  late final List<String> tiles;
  bool checked = false;

  Ex get ex => widget.ex;
  String get spoken => ex.word?.id ?? ex.sentence?.text ?? ex.article?.zh ?? ex.say!;

  @override
  void initState() {
    super.initState();
    tiles = ex.type == ExType.order ? ([...ex.sentence!.zh]..shuffle()) : const [];
    if (ex.listening || ex.type == ExType.intro) {
      WidgetsBinding.instance.addPostFrameCallback((_) => app.voice.say(spoken));
    }
  }

  void _pick(int i) {
    if (picked != null) return;
    setState(() => picked = i);
    if (widget.reveal && !ex.listening) app.voice.say(spoken);
    widget.onAnswer(i == ex.answer);
  }

  void _check() {
    if (checked) return;
    setState(() => checked = true);
    if (widget.reveal) app.voice.say(spoken);
    widget.onAnswer(built.map((i) => tiles[i]).join() == ex.sentence!.text);
  }

  String get _task => switch (ex.type) {
        ExType.intro => app.t('new_word'),
        ExType.hear || ExType.sentenceHear => app.t('q_hear'),
        ExType.meaning || ExType.sentenceRead => app.t('q_meaning'),
        ExType.character => app.t('q_character'),
        ExType.idiom => app.t('q_idiom'),
        ExType.mistake => app.t('q_mistake'),
        ExType.tone => app.t('q_tone'),
        ExType.blank => app.t('q_blank'),
        ExType.order => app.t('q_order'),
      };

  /// The big blue porcelain plate a word is served on.
  Widget _plate(String text, double size, {Widget? below}) => Press(
        face: brand,
        edge: brandDeep,
        depth: 7,
        radius: 30,
        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
        child: SizedBox(
          width: double.infinity,
          child: Column(children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text(text, style: hanzi(size, color: onBrand))),
            if (below != null) ...[const SizedBox(height: 10), below],
          ]),
        ),
      );

  Widget _bigListen() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        SizedBox(
          width: 96,
          height: 96,
          child: Semantics(
            label: app.t('listen'),
            child: Press(
              onTap: () => app.voice.say(spoken),
              face: brand,
              edge: brandDeep,
              depth: 6,
              radius: 30,
              child: Center(child: Icon(Icons.volume_up_rounded, size: 48, color: onBrand)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SpeakButton(spoken, slow: true, size: 34),
      ]);

  Widget _prompt() {
    final w = ex.word, s = ex.sentence;
    final answered = picked != null || checked;
    switch (ex.type) {
      case ExType.intro:
        return Column(children: [
          _plate(w!.id, 92),
          const SizedBox(height: 14),
          PinyinTones(w.py, fontSize: 24),
          const SizedBox(height: 18),
          Text(app.tr(w.t), style: h1.copyWith(fontSize: 24), textAlign: TextAlign.center),
          const SizedBox(height: 18),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            SpeakButton(w.id, size: 36),
            SpeakButton(w.id, size: 36, slow: true),
          ]),
        ]);
      case ExType.hear:
      case ExType.sentenceHear:
        return Column(children: [
          _bigListen(),
          if (answered && widget.reveal) ...[
            const SizedBox(height: 12),
            Text(spoken, style: hanzi(28), textAlign: TextAlign.center),
            Text(w?.pinyin ?? s!.py, style: soft, textAlign: TextAlign.center),
          ],
        ]);
      case ExType.tone:
        return Column(children: [
          _plate(w!.id, 64),
          const SizedBox(height: 16),
          _bigListen(),
        ]);
      case ExType.meaning:
        return Column(children: [
          _plate(w!.id, 84),
          const SizedBox(height: 10),
          if (answered && widget.reveal) PinyinTones(w.py),
        ]);
      case ExType.character:
        return Column(children: [
          Text(app.tr(w!.t), style: h1, textAlign: TextAlign.center),
          const SizedBox(height: 10),
          if (answered && widget.reveal) PinyinTones(w.py),
        ]);
      case ExType.mistake:
        return const Center(child: Cub('read', size: 150));
      case ExType.idiom:
        return Column(children: [
          Text(app.tr(ex.article!.t), style: h1, textAlign: TextAlign.center),
          if (answered && widget.reveal) ...[
            const SizedBox(height: 10),
            Text(app.tr(ex.article!.body).split('\n\n').first, style: soft, textAlign: TextAlign.center),
          ],
        ]);
      case ExType.sentenceRead:
        return Column(children: [
          Text(s!.text, style: hanzi(34), textAlign: TextAlign.center),
          if (answered && widget.reveal) Text(s.py, style: soft, textAlign: TextAlign.center),
        ]);
      case ExType.blank:
        final shown = [
          for (var i = 0; i < s!.zh.length; i++)
            i == ex.gap && !(answered && widget.reveal) ? '＿＿' : s.zh[i]
        ].join();
        return Column(children: [
          Text(shown, style: hanzi(30), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(app.tr(s.t), style: body, textAlign: TextAlign.center),
        ]);
      case ExType.order:
        return Text(app.tr(s!.t), style: h2, textAlign: TextAlign.center);
    }
  }

  Widget _option(int i) {
    final answered = picked != null;
    final isRight = i == ex.answer;
    var border = line;
    var fill = surface;
    if (answered && widget.reveal && isRight) {
      border = right;
      fill = rightPale;
    } else if (answered && picked == i) {
      border = widget.reveal ? wrong : brand;
      fill = widget.reveal ? wrongPale : brandPale;
    }
    final text = ex.options[i];
    final Widget label = switch (ex.type) {
      ExType.character || ExType.blank || ExType.idiom || ExType.mistake => Text(text, style: hanzi(28), textAlign: TextAlign.center),
      ExType.tone => PinyinTones(text.split(' ')),
      _ => Text(text, style: body.copyWith(fontWeight: FontWeight.w600)),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        color: fill,
        border: border,
        onTap: answered ? null : () => _pick(i),
        child: Row(children: [
          Expanded(child: label),
          if (answered && widget.reveal && isRight) Icon(Icons.check_circle, color: right),
          if (answered && widget.reveal && picked == i && !isRight)
            Icon(Icons.cancel, color: wrong),
        ]),
      ),
    );
  }

  Widget _tile(String text, VoidCallback? onTap, {bool used = false}) => Opacity(
        opacity: used ? .25 : 1,
        child: Panel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          onTap: used || checked ? null : onTap,
          child: Text(text, style: hanzi(24)),
        ),
      );

  Widget _order() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          constraints: const BoxConstraints(minHeight: 76),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: brandPale.withAlpha(110), borderRadius: BorderRadius.circular(16)),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final i in built) _tile(tiles[i], () => setState(() => built.remove(i))),
          ]),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
          for (var i = 0; i < tiles.length; i++)
            _tile(tiles[i], () => setState(() => built.add(i)), used: built.contains(i)),
        ]),
        const SizedBox(height: 18),
        if (!checked)
          BigButton(app.t('check'), onPressed: built.length == tiles.length ? _check : null)
        else if (widget.reveal) ...[
          Text(ex.sentence!.text, style: hanzi(24), textAlign: TextAlign.center),
          Text(ex.sentence!.py, style: soft, textAlign: TextAlign.center),
        ],
      ]);

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(_task, style: h2.copyWith(fontSize: 21)),
          const SizedBox(height: 22),
          _prompt(),
          const SizedBox(height: 26),
          if (ex.type == ExType.order) _order(),
          for (var i = 0; i < ex.options.length; i++) _option(i),
        ],
      );
}
