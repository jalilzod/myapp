import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../content.dart';
import '../exercises.dart';
import '../fun.dart';
import '../state.dart';
import '../theme.dart';
import 'partners.dart';
import 'runner.dart';
import 'tone_check.dart';
import 'writing.dart';

class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key});
  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  int level = 1;

  List<Word> _pick(int n, [bool Function(Word)? where]) {
    final list = app.content.wordsUpTo(level).where(where ?? (_) => true).toList()..shuffle();
    return list.take(n).toList();
  }

  List<Sentence> _sentences(int n, [bool Function(Sentence)? where]) {
    final list = app.content.sentencesUpTo(level).where(where ?? (_) => true).toList()..shuffle();
    return list.take(n).toList();
  }

  void _run(String ref, String title, List<Ex> Function() make) =>
      push(context, Runner(title: title, kind: 'game', ref: ref, make: make));

  @override
  Widget build(BuildContext context) {
    final mk = ExMaker(level);
    final games = [
      _card('声', 'g_tone', const Color(0xFF2B62DE),
          () => _run('tone', app.t('g_tone'), () => [for (final w in _pick(10, mk.canTone)) mk.tone(w)])),
      _card('对', 'g_match', const Color(0xFFCF3826), () => push(context, MatchGame(words: _pick(60)))),
      _card('听', 'g_listen', const Color(0xFF0C7F6B),
          () => _run('listen', app.t('g_listen'), () => [for (final w in _pick(8)) mk.hear(w), for (final s in _sentences(4)) mk.sentenceHear(s)])),
      _card('句', 'g_order', const Color(0xFF7A46C8),
          () => _run('order', app.t('g_order'), () => [for (final s in _sentences(8, (s) => s.zh.length > 3)) mk.order(s)])),
      _card('快', 'g_speed', const Color(0xFFB85400), () => push(context, SpeedGame(level: level))),
      _card('写', 'g_write', const Color(0xFFBC2C74),
          () => push(context, WritingScreen(chars: _pick(12).map((w) => w.id).join().split('').toSet().take(8).toList(), ref: 'write'))),
    ];
    return ListView(
        padding: EdgeInsets.fromLTRB(0, MediaQuery.paddingOf(context).top + 18, 0, 24),
        children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Text(app.t('games'), style: h1)),
          const SizedBox(height: 12),
          if (friendsOn) Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
            child: ListenableBuilder(listenable: app, builder: (context, _) => _partners(context)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
            child: _card('说', 'tone_check', const Color(0xFFA90F08), () => push(context, const ToneCheck()),
                height: 170, picture: 'gaoshanliushui'),
          ),
          PillBar(children: [
            for (final l in app.content.levels)
              Pill(hskName(l), on: level == l, onTap: () => setState(() => level = l)),
          ]),
          const SizedBox(height: 16),
          for (var i = 0; i < games.length; i += 2)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 13),
              child: Row(children: [
                Expanded(child: games[i]),
                const SizedBox(width: 13),
                Expanded(child: games[i + 1]),
              ]),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: _card('成语', 'g_idiom', const Color(0xFF1A3193),
                () => _run('chengyu', app.t('g_idiom'), mk.idioms), height: 150),
          ),
        ]);
  }

  Widget _partners(BuildContext context) => Panel(
        onTap: () => push(context, const PartnersScreen()),
        child: Row(children: [
          Text('友', style: brush(44, color: accent)),
          const SizedBox(width: 14),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(app.t('partners'), style: h2),
            Text(app.t('partners_about'), style: soft),
          ])),
          if (app.news > 0) NewsDot(app.news) else Icon(Icons.chevron_right_rounded, color: brand, size: 28),
        ]),
      );

  Widget _card(String zh, String key, Color color, VoidCallback go, {double height = 180, String? picture}) => Press(
        onTap: go,
        face: color,
        edge: Color.lerp(color, Colors.black, .3)!,
        depth: 6,
        radius: 26,
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Stack(children: [
            if (picture != null) ...[
              Positioned.fill(
                  child: Image.asset('assets/photos/$picture.webp',
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink())),
              const Positioned.fill(child: ColoredBox(color: Color(0x66100A20))),
            ],
            Positioned(
                right: -6,
                top: -18,
                child: Text(zh, style: brush(122, color: Colors.white.withAlpha(66)))),
            Positioned(
              left: 15,
              right: 10,
              bottom: 13,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(app.t(key),
                    style: const TextStyle(fontSize: 18, height: 1.15, fontWeight: FontWeight.w900, color: Colors.white)),
                const SizedBox(height: 3),
                Text(app.t('${key}_about'),
                    style: const TextStyle(fontSize: 13, height: 1.25, fontWeight: FontWeight.w500, color: Colors.white)),
              ]),
            ),
          ]),
        ),
      );
}

/// Three rounds of six pairs: characters on the left, meanings on the right.
class MatchGame extends StatefulWidget {
  const MatchGame({super.key, required this.words});
  final List<Word> words;
  @override
  State<MatchGame> createState() => _MatchGameState();
}

class _MatchGameState extends State<MatchGame> {
  static const rounds = 3, pairs = 6;
  int round = 0, correct = 0;
  List<Word> left = [], rightSide = [];
  final Set<String> gone = {}, slipped = {};
  final Map<String, bool> answers = {};
  Word? a, b;
  bool bad = false, finished = false;
  late final List<List<Word>> sets = _makeSets();

  /// No two words in one round may share a meaning.
  List<List<Word>> _makeSets() {
    final rest = [...widget.words];
    return List.generate(rounds, (_) {
      final set = <Word>[];
      final seen = <String>{};
      for (final w in [...rest]) {
        if (set.length == pairs) break;
        if (seen.add(app.tr(w.t).split(RegExp('[,;(]')).first.trim())) {
          set.add(w);
          rest.remove(w);
        }
      }
      return set;
    });
  }

  @override
  void initState() {
    super.initState();
    _deal();
  }

  void _deal() {
    left = [...sets[round]]..shuffle();
    rightSide = [...sets[round]]..shuffle();
    gone.clear();
  }

  Future<void> _tap(Word w, bool isLeft) async {
    if (bad || gone.contains(w.id)) return;
    setState(() => isLeft ? a = w : b = w);
    if (isLeft) app.voice.say(w.id);
    final x = a, y = b;
    if (x == null || y == null) return;
    if (x.id == y.id) {
      setState(() {
        gone.add(x.id);
        a = b = null;
      });
      final clean = !slipped.contains(x.id);
      answers[x.id] = clean;
      if (clean) correct++;
      if (gone.length == sets[round].length) {
        if (round + 1 < rounds) {
          setState(() {
            round++;
            _deal();
          });
        } else {
          setState(() => finished = true);
          await app.finish('game', 'match', correct, answers.length, answers: answers);
        }
      }
    } else {
      slipped.addAll([x.id, y.id]);
      setState(() => bad = true);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      setState(() {
        bad = false;
        a = b = null;
      });
    }
  }

  Widget _card(Word w, bool isLeft) {
    final on = (isLeft ? a : b)?.id == w.id;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: gone.contains(w.id) ? 0 : 1,
          child: SizedBox(
            width: double.infinity,
            child: Panel(
              padding: const EdgeInsets.all(6),
              color: on ? (bad ? wrongPale : brandPale) : surface,
              border: on ? (bad ? wrong : brand) : line,
              onTap: () => _tap(w, isLeft),
              child: Center(
                child: isLeft
                    ? FittedBox(child: Text(w.id, style: hanzi(28)))
                    : Text(app.tr(w.t),
                        style: soft.copyWith(color: ink), textAlign: TextAlign.center,
                        maxLines: 3, overflow: TextOverflow.ellipsis),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (finished) return ResultScreen(correct: correct, total: answers.length);
    return Scaffold(
      appBar: AppBar(title: Text('${app.t('g_match')}  ${round + 1} / $rounds')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: Column(children: [for (final w in left) _card(w, true)])),
            Expanded(child: Column(children: [for (final w in rightSide) _card(w, false)])),
          ]),
        ),
      ),
    );
  }
}

/// Sixty seconds: does this character mean this? Yes or no.
class SpeedGame extends StatefulWidget {
  const SpeedGame({super.key, required this.level});
  final int level;
  @override
  State<SpeedGame> createState() => _SpeedGameState();
}

class _SpeedGameState extends State<SpeedGame> {
  final r = Random();
  late final List<Word> pool = app.content.wordsUpTo(widget.level);
  late final ExMaker mk = ExMaker(widget.level);
  int left = 60, correct = 0, total = 0;
  bool? lastOk;
  bool finished = false;
  late Word word;
  late String shown;
  late bool isTrue;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    _deal();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => left--);
      if (left <= 0) _finish();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _deal() {
    word = pool[r.nextInt(pool.length)];
    isTrue = r.nextBool();
    final ex = mk.meaning(word);
    shown = isTrue ? app.tr(word.t) : ex.options[(ex.answer + 1) % ex.options.length];
  }

  void _say(bool yes) {
    if (finished) return;
    setState(() {
      lastOk = yes == isTrue;
      total++;
      if (lastOk!) correct++;
      _deal();
    });
    if (total >= 60) _finish();
  }

  void _finish() {
    if (finished) return;
    timer?.cancel();
    setState(() => finished = true);
    if (total > 0) app.finish('game', 'speed', correct, total);
  }

  @override
  Widget build(BuildContext context) {
    if (finished) return ResultScreen(correct: correct, total: total);
    return Scaffold(
      appBar: AppBar(title: Text('$left  ·  ✓ $correct')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            Bar(left / 60, height: 16),
            const Spacer(),
            Press(
              face: lastOk == false ? wrong : brand,
              edge: lastOk == false ? Color.lerp(wrong, Colors.black, .28)! : brandDeep,
              depth: 7,
              radius: 30,
              padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
              child: SizedBox(
                  width: double.infinity,
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(word.id, style: hanzi(88, color: onBrand)))),
            ),
            const SizedBox(height: 18),
            Text(shown, style: h1, textAlign: TextAlign.center),
            const Spacer(),
            Row(children: [
              Expanded(child: BigButton(app.t('no'), color: wrong, onPressed: () => _say(false))),
              const SizedBox(width: 14),
              Expanded(child: BigButton(app.t('yes'), color: right, onPressed: () => _say(true))),
            ]),
          ]),
        ),
      ),
    );
  }
}
