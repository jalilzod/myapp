import 'dart:async';

import 'package:flutter/material.dart';

import '../exercises.dart';
import '../fun.dart';
import '../state.dart';
import '../theme.dart';
import 'journey.dart';
import 'mock_exam.dart';

class ExamStart extends StatelessWidget {
  const ExamStart({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(app.t('hsk_test'))),
        body: ListenableBuilder(
          listenable: app,
          builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 28), children: [
            const Center(child: Cub('read', size: 150)),
            const SizedBox(height: 10),
            Text(app.t('mock_title'), style: h1),
            const SizedBox(height: 4),
            Text(app.t('mock_short'), style: body),
            const SizedBox(height: 14),
            for (final l in app.content.levels)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Panel(
                  onTap: () => push(context, MockIntro(level: l)),
                  child: Row(children: [
                    Expanded(child: Text('HSK $l', style: h1.copyWith(color: levelColor(l)))),
                    Text(_best(l), style: h2),
                    Icon(Icons.chevron_right_rounded, color: brand),
                  ]),
                ),
              ),
            const SizedBox(height: 18),
            Text(app.t('quick_title'), style: h1),
            const SizedBox(height: 4),
            Text(app.t('exam_about'), style: body),
            const SizedBox(height: 14),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final l in app.content.levels)
                Pill('HSK $l', on: l == app.level, onTap: () => push(context, ExamScreen(level: l))),
            ]),
          ]),
        ),
      );

  /// The best result of the parts that are done, for example "154 / 200".
  String _best(int level) {
    final best = app.mockBest(level).values;
    return best.isEmpty ? '' : '${best.fold(0, (a, b) => a + b)} / ${best.length * 100}';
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
    final m = left ~/ 60, s = (left % 60).toString().padLeft(2, '0');
    return Scaffold(
      appBar: AppBar(
        title: Text('${app.t(ex.listening ? 'listening' : 'reading')}  ${at + 1} / ${qs.length}'),
        actions: [Padding(padding: const EdgeInsets.only(right: 16), child: Text('$m:$s', style: h2))],
      ),
      body: ExView(ex, key: ValueKey(at), reveal: false, onAnswer: (ok) => setState(() => marks[at] = ok)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(children: [
            Expanded(
              child: marks.containsKey(at)
                  ? BigButton(app.t('next'), onPressed: _forward)
                  : QuietButton(app.t('skip'), onPressed: _forward),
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
      appBar: AppBar(title: Text('HSK ${widget.level}')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Center(child: Cub(passed ? 'joy' : 'read', size: 170)),
        Text('${l + r} / 200', style: h1.copyWith(fontSize: 44, color: passed ? right : wrong), textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(app.t(passed ? 'exam_pass' : 'exam_fail'), style: body, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: _part('listening', l)),
          const SizedBox(width: 12),
          Expanded(child: _part('reading', r)),
        ]),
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
        BigButton(app.t('done'), onPressed: () => Navigator.of(context).pop()),
      ]),
    );
  }

  Widget _part(String key, int score) => Panel(
        child: Column(children: [
          Text(app.t(key), style: soft),
          Text('$score', style: h1),
        ]),
      );
}
