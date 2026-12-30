import 'dart:async';

import 'package:flutter/material.dart';

import '../content.dart';
import '../exam_look.dart';
import '../exercises.dart';
import '../mock.dart';
import '../state.dart';
import '../theme.dart';
import 'journey.dart';
import 'mock_exam.dart';

class ExamStart extends StatelessWidget {
  const ExamStart({super.key});

  @override
  Widget build(BuildContext context) => PhoneBar(
        child: Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white),
          body: ListenableBuilder(
            listenable: app,
            builder: (context, _) => ListView(padding: EdgeInsets.zero, children: [
              SizedBox(
                height: 300,
                child: Stack(fit: StackFit.expand, children: [
                  ShadedPhoto('assets/photos/map_jingju.webp', fadeTo: ground),
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 62,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('HSK 3.0', style: capital(Colors.white, size: 13)),
                      const SizedBox(height: 4),
                      Text(app.t('mock_title'), style: h1.copyWith(fontSize: 38, height: 1.1, color: Colors.white)),
                    ]),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(app.t('mock_short'), style: body.copyWith(color: inkSoft)),
                  const SizedBox(height: 20),
                  FutureBuilder<List<Mock>>(
                    future: Mock.load(),
                    builder: (context, snap) => Column(children: [
                      for (var i = 0; i < _mockLevels.length; i += 2)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(children: [
                            for (final (n, l) in _mockLevels.skip(i).take(2).indexed) ...[
                              if (n > 0) const SizedBox(width: 12),
                              Expanded(child: _LevelCard(l, snap.data?.where((m) => m.level == l).toList() ?? const [])),
                            ],
                            if (i + 1 == _mockLevels.length) const Expanded(child: SizedBox()),
                          ]),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 24),
                  Text(app.t('csca_title'), style: h1.copyWith(fontSize: 24)),
                  const SizedBox(height: 6),
                  Text(app.t('csca_short'), style: body.copyWith(color: inkSoft)),
                  const SizedBox(height: 16),
                  FutureBuilder<List<Mock>>(
                    future: Mock.load(),
                    builder: (context, snap) => Column(children: [
                      for (final m in snap.data?.where((m) => m.csca) ?? const <Mock>[])
                        Padding(padding: const EdgeInsets.only(bottom: 12), child: _SubjectCard(m)),
                    ]),
                  ),
                  const SizedBox(height: 24),
                  Text(app.t('quick_title'), style: h1.copyWith(fontSize: 24)),
                  const SizedBox(height: 6),
                  Text(app.t('exam_about'), style: body.copyWith(color: inkSoft)),
                  const SizedBox(height: 16),
                  Flat(
                    padding: EdgeInsets.zero,
                    child: Row(children: [
                      for (final l in app.content.levels)
                        Expanded(
                          child: Semantics(
                            button: true,
                            label: hskName(l),
                            excludeSemantics: true,
                            child: InkWell(
                              onTap: () => push(context, ExamScreen(level: l)),
                              child: Container(
                                height: 62,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                    border: l == app.content.levels.last ? null : Border(right: BorderSide(color: line))),
                                child: Column(mainAxisSize: MainAxisSize.min, children: [
                                  Text('HSK', style: capital(inkSoft, size: 9)),
                                  Text(l == 7 ? '7–9' : '$l', style: h1.copyWith(fontSize: l == 7 ? 18 : 22, color: levelColor(l))),
                                ]),
                              ),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      );
}

/// One exam as a photo with its number.
class _LevelCard extends StatelessWidget {
  const _LevelCard(this.level, this.mocks);
  final int level;
  final List<Mock> mocks;

  double _share(Mock m) {
    final best = app.mockBest(m.level, m.paper).values;
    return best.isEmpty ? 0 : best.fold(0, (a, b) => a + b) / (100 * best.length);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 204,
          child: Stack(fit: StackFit.expand, children: [
            ShadedPhoto(examPhoto(level), top: .3, bottom: .88),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('HSK', style: capital(Colors.white, size: 13)),
                Text('$level',
                    style: const TextStyle(fontSize: 60, height: 1, fontWeight: FontWeight.w900, color: Colors.white)),
                const Spacer(),
                if (mocks.isNotEmpty)
                  Text('${mocks.first.count} ${app.t('mock_questions')} · ${mocks.first.minutes} ${app.t('min')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: soft.copyWith(fontSize: 13, color: Colors.white)),
                const SizedBox(height: 8),
                // One short line for each test. It fills with the best score.
                Row(children: [
                  for (final m in mocks) ...[
                    if (m != mocks.first) const SizedBox(width: 6),
                    Expanded(child: Thread(_share(m), height: 4, color: gold, back: Colors.white30)),
                  ],
                ]),
              ]),
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: () => push(context, MockIntro(level: level))),
            ),
          ]),
        ),
      ),
    );
  }
}

/// One subject of the CSCA as a wide photo with its Chinese name.
class _SubjectCard extends StatelessWidget {
  const _SubjectCard(this.mock);
  final Mock mock;

  @override
  Widget build(BuildContext context) {
    final best = app.mockBest(mock.level).values;
    return Semantics(
      button: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(children: [
          Positioned.fill(child: ShadedPhoto(examPhoto(mock.level), top: .5, bottom: .8)),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(cscaNames[mock.level]!, style: hanzi(32, color: Colors.white, weight: FontWeight.w700))),
                if (best.isNotEmpty) Text('${best.first}', style: h1.copyWith(color: Colors.white)),
              ]),
              const SizedBox(height: 4),
              Text(mockName(mock.level), style: h2.copyWith(fontSize: 17, color: Colors.white)),
              const SizedBox(height: 2),
              Text('${mock.count} ${app.t('mock_questions')} · ${mock.minutes} ${app.t('min')}',
                  style: soft.copyWith(fontSize: 13, color: Colors.white)),
              const SizedBox(height: 12),
              Thread(best.isEmpty ? 0 : best.first / 100, height: 4, color: gold, back: Colors.white30),
            ]),
          ),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: () => push(context, MockIntro(level: mock.level))),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Like the real thing: a clock, no hints, and the answers only at the end.
class ExamScreen extends StatefulWidget {
  const ExamScreen({super.key, required this.level});
  final int level;
  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  late final List<Ex> qs = ExMaker(widget.level).exam();
  final Map<int, bool> marks = {};
  int at = 0, left = 20 * 60;
  bool finished = false;
  Timer? timer;

  @override
  void initState() {
    super.initState();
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

  Future<void> _finish() async {
    if (finished) return;
    timer?.cancel();
    await app.voice.stop();
    if (!mounted) return;
    setState(() => finished = true);
    final words = <String, bool>{};
    for (var i = 0; i < qs.length; i++) {
      final w = qs[i].word;
      if (w != null && marks.containsKey(i)) words[w.id] = marks[i]!;
    }
    await app.finish('test', 'hsk${widget.level}', marks.values.where((v) => v).length, qs.length, answers: words);
  }

  void _forward() {
    if (at + 1 < qs.length) {
      setState(() => at++);
    } else {
      _finish();
    }
  }

  int _score(bool listening) {
    var ok = 0, n = 0;
    for (var i = 0; i < qs.length; i++) {
      if (qs[i].listening != listening) continue;
      n++;
      if (marks[i] == true) ok++;
    }
    return n == 0 ? 0 : (100 * ok / n).round();
  }

  @override
  Widget build(BuildContext context) => finished ? _report(context) : _question();

  Widget _question() {
    final ex = qs[at];
    return Scaffold(
      appBar: AppBar(
        title: Text('${app.t(ex.listening ? 'listening' : 'reading')}  ${at + 1} / ${qs.length}', style: h2),
        actions: [Center(child: ExamClock(left))],
        bottom: PreferredSize(preferredSize: const Size.fromHeight(3), child: Thread((at + 1) / qs.length)),
      ),
      body: ExView(ex, key: ValueKey(at), reveal: false, onAnswer: (ok) => setState(() => marks[at] = ok)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(children: [
            Expanded(
              child: marks.containsKey(at)
                  ? Solid(app.t('next'), onPressed: _forward)
                  : Solid(app.t('skip'), quiet: true, onPressed: _forward),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _report(BuildContext context) {
    final l = _score(true), r = _score(false);
    final passed = l + r >= 120;
    return Scaffold(
      appBar: AppBar(title: Text(hskName(widget.level))),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Center(child: ScoreRing(l + r, 200)),
        const SizedBox(height: 18),
        Text(app.t(passed ? 'exam_pass' : 'exam_fail'), style: body, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        Flat(child: PartScore(name: app.t('listening'), score: l)),
        const SizedBox(height: 12),
        Flat(child: PartScore(name: app.t('reading'), score: r)),
        const SizedBox(height: 24),
        Text(app.t('mistakes'), style: h2),
        const SizedBox(height: 8),
        for (var i = 0; i < qs.length; i++)
          if (marks[i] != true)
            Container(
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: line))),
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(qs[i].word?.id ?? qs[i].sentence!.text, style: hanzi(22)),
                  Text(qs[i].word?.pinyin ?? qs[i].sentence!.py, style: soft.copyWith(color: brand)),
                  Text(app.tr(qs[i].word?.t ?? qs[i].sentence!.t), style: body),
                ])),
                SpeakButton(qs[i].word?.id ?? qs[i].sentence!.text),
              ]),
            ),
        const SizedBox(height: 20),
        Solid(app.t('done'), onPressed: () => Navigator.of(context).pop()),
      ]),
    );
  }
}

const _mockLevels = [1, 2, 3, 4, 5, 6];
