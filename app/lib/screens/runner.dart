import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../exercises.dart';
import '../fun.dart';
import '../state.dart';
import '../theme.dart';

/// Runs a list of questions. A wrong answer comes back once at the end, but
/// only the first try counts for points.
class Runner extends StatefulWidget {
  const Runner({super.key, required this.title, required this.make, required this.kind, required this.ref, this.onDuel});
  final String title;
  final List<Ex> Function() make;
  final String kind; // unit, game, grammar or review
  final String ref;

  /// A challenge: every question once. Gets the score and the time, returns the text to show.
  final Future<String> Function(int correct, int ms)? onDuel;
  @override
  State<Runner> createState() => _RunnerState();
}

class _RunnerState extends State<Runner> {
  late List<Ex> queue = widget.make();
  late int firstRound = queue.length;
  int at = 0, correct = 0, total = 0, combo = 0;
  bool? lastOk;
  bool finished = false;
  final Map<String, bool> answers = {};
  final Stopwatch clock = Stopwatch()..start();

  void _answer(bool ok) {
    final ex = queue[at];
    if (at < firstRound) {
      total++;
      if (ok) correct++;
      if (ex.word != null) answers[ex.word!.id] = (answers[ex.word!.id] ?? true) && ok;
      if (!ok && widget.onDuel == null) queue.add(ex);
    }
    if (ok) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
    setState(() {
      lastOk = ok;
      combo = ok ? combo + 1 : 0;
    });
  }

  void _next() {
    if (at + 1 < queue.length) {
      setState(() {
        at++;
        lastOk = null;
      });
      return;
    }
    clock.stop();
    unawaited(app.finish(widget.kind, widget.ref, correct, total, answers: answers));
    setState(() => finished = true);
  }

  void _again() => setState(() {
        queue = widget.make();
        firstRound = queue.length;
        at = correct = total = combo = 0;
        lastOk = null;
        finished = false;
        answers.clear();
      });

  Future<void> _leave() async {
    if (at == 0) {
      Navigator.of(context).pop();
      return;
    }
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(app.t('leave_title')),
        content: Text(app.t('leave_about')),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(app.t('leave'))),
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(app.t('stay'))),
        ],
      ),
    );
    if (go == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    if (queue.isEmpty) {
      return Scaffold(appBar: AppBar(title: Text(widget.title)), body: Center(child: Text(app.t('nothing_here'))));
    }
    if (finished) {
      final duel = widget.onDuel;
      return ResultScreen(
          correct: correct,
          total: total,
          onAgain: duel == null ? _again : null,
          extra: duel == null
              ? null
              : DuelNote(() => duel(correct, clock.elapsedMilliseconds.clamp(1000, 3600000))));
    }
    final ex = queue[at];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 20, 6),
            child: Row(children: [
              IconButton(
                  tooltip: app.t('leave'), onPressed: _leave, icon: Icon(Icons.close_rounded, color: inkSoft, size: 28)),
              Expanded(child: Bar(at / queue.length, height: 16)),
              SizedBox(
                width: 46,
                child: combo < 2
                    ? null
                    : Text('×$combo',
                        textAlign: TextAlign.right,
                        style: body.copyWith(fontSize: 18, fontWeight: FontWeight.w900, color: accent)),
              ),
            ]),
          ),
          Expanded(child: ExView(ex, key: ValueKey(at), onAnswer: _answer)),
          _foot(ex),
        ]),
      ),
    );
  }

  Widget _foot(Ex ex) {
    final ok = lastOk;
    if (ok == null) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
          child: ex.scored
              ? const SizedBox(width: double.infinity)
              : SizedBox(width: double.infinity, child: BigButton(app.t('next'), onPressed: _next)),
        ),
      );
    }
    final color = ok ? right : wrong;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => FractionalTranslation(translation: Offset(0, v * .5), child: child),
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
              color: ok ? rightPale : wrongPale,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: SafeArea(
            top: false,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.only(right: 120),
                child: Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(ok ? (combo >= 5 ? '太棒了' : '对') : '再试试', style: brush(34, color: color)),
                  Text(app.t(ok ? 'correct' : 'not_quite'), style: h2.copyWith(fontSize: 21, color: color)),
                ]),
              ),
              const SizedBox(height: 12),
              BigButton(app.t('next'), onPressed: _next, color: color),
            ]),
          ),
        ),
        Positioned(right: 14, top: -66, child: IgnorePointer(child: Cub(ok ? 'joy' : 'oops', size: 122))),
      ]),
    );
  }
}

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.correct, required this.total, this.onAgain, this.extra});
  final int correct;
  final int total;
  final VoidCallback? onAgain;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final share = total == 0 ? 0.0 : correct / total;
    final (zh, key, mood) = share >= .9
        ? ('太棒了', 'r_great', 'joy')
        : share >= .6
            ? ('不错', 'r_good', 'hi')
            : ('加油', 'r_try', 'read');
    return Scaffold(
      body: Stack(children: [
        SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 20, 24, 24), children: [
            Center(child: Cub(mood, size: 190)),
            Text(zh, style: brush(68, color: accent), textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(app.t(key), style: h2, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: correct.toDouble()),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => Text('${v.round()} / $total',
                  style: h1.copyWith(fontSize: 46), textAlign: TextAlign.center),
            ),
            const SizedBox(height: 18),
            if (extra != null) ...[extra!, const SizedBox(height: 12)],
            ListenableBuilder(
              listenable: app,
              builder: (_, __) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final b in app.justEarned) ...[
                  Panel(
                    color: noticePale,
                    child: Row(children: [
                      Seal(b, size: 58),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(app.t('new_badge'), style: soft.copyWith(color: ink)),
                        Text(app.t('badge_${b.id}'), style: h2),
                      ])),
                    ]),
                  ),
                  const SizedBox(height: 12),
                ],
                Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(app.t('quests'), style: h2),
                    const SizedBox(height: 4),
                    const QuestList(),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 22),
            BigButton(app.t('done'), onPressed: () => Navigator.of(context).pop()),
            if (onAgain != null) ...[
              const SizedBox(height: 10),
              QuietButton(app.t('again'), onPressed: onAgain),
            ],
          ]),
        ),
        if (share >= .9) const Positioned.fill(child: Confetti()),
      ]),
    );
  }
}

/// Sends the result of a challenge and shows how it ended. Can be sent again
/// when the internet was gone, so a good score is not lost.
class DuelNote extends StatefulWidget {
  const DuelNote(this.send, {super.key});
  final Future<String> Function() send;
  @override
  State<DuelNote> createState() => _DuelNoteState();
}

class _DuelNoteState extends State<DuelNote> {
  late Future<String> result = widget.send();

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: result,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()));
          }
          if (snap.hasError) {
            return Column(children: [
              Text(app.t('duel_not_sent'), style: body, textAlign: TextAlign.center),
              const SizedBox(height: 10),
              QuietButton(app.t('again'), onPressed: () => setState(() {
                    result = widget.send();
                  })),
            ]);
          }
          return Panel(
              color: brandPale, child: Text(snap.data!, style: h2, textAlign: TextAlign.center));
        },
      );
}
