import 'package:flutter/material.dart';

import '../content.dart';
import '../exercises.dart';
import '../fun.dart';
import '../state.dart';
import '../theme.dart';
import 'learn.dart';
import 'runner.dart';

class GrammarList extends StatefulWidget {
  const GrammarList({super.key});
  @override
  State<GrammarList> createState() => _GrammarListState();
}

class _GrammarListState extends State<GrammarList> {
  int? picked;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(app.t('grammar'), style: h2)),
        body: ListenableBuilder(
          listenable: app,
          builder: (context, _) {
            final all = app.content.grammar;
            bool isDone(Grammar g) => app.done.contains('grammar:${g.id}');
            final levels = all.map((g) => g.level).toSet().toList()..sort();
            final open = all.where((g) => !isDone(g));
            final level = picked ?? (open.isEmpty ? 1 : open.first.level);
            final list = all.where((g) => g.level == level).toList();
            final n = list.where(isDone).length;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              PillBar(children: [
                for (final l in levels) Pill('HSK $l', on: l == level, onTap: () => setState(() => picked = l)),
              ]),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
                child: Row(children: [
                  Expanded(child: Bar(list.isEmpty ? 0 : n / list.length, height: 14)),
                  const SizedBox(width: 12),
                  Text('$n ${app.t('of')} ${list.length}', style: body.copyWith(fontWeight: FontWeight.w700)),
                ]),
              ),
              Expanded(
                child: ListView.separated(
                  key: ValueKey(level),
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _tile(list[i], isDone(list[i])),
                ),
              ),
            ]);
          },
        ),
      );

  Widget _tile(Grammar g, bool done) => Panel(
        onTap: () => push(context, GrammarPage(g)),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: done ? gold : brandPale, shape: BoxShape.circle),
            child: Icon(done ? Icons.check_rounded : Icons.menu_book_rounded, color: done ? night : brand, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(app.tr(g.t), style: h2.copyWith(fontSize: 17)),
            const SizedBox(height: 4),
            Text(g.pattern, style: hanzi(18, color: brand)),
          ])),
        ]),
      );
}

class GrammarPage extends StatelessWidget {
  const GrammarPage(this.g, {super.key});
  final Grammar g;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 32), children: [
          Text(app.tr(g.t), style: h1),
          const SizedBox(height: 16),
          Press(
              face: brand,
              edge: brandDeep,
              depth: 6,
              radius: 26,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              child: Text(g.pattern, style: hanzi(27, color: onBrand), textAlign: TextAlign.center)),
          const SizedBox(height: 16),
          Text(app.tr(g.body), style: body),
          if (g.mistake.length == 2) ...[
            const SizedBox(height: 18),
            _say(false, g.mistake[0]),
            const SizedBox(height: 8),
            _say(true, g.mistake[1]),
          ],
          const SizedBox(height: 20),
          Text(app.t('examples'), style: h2),
          const SizedBox(height: 8),
          for (final s in g.examples) SentenceRow(s),
          const SizedBox(height: 12),
          BigButton(app.t('practice'),
              onPressed: () => push(
                  context,
                  Runner(
                      title: app.tr(g.t),
                      kind: 'grammar',
                      ref: 'grammar:${g.id}',
                      make: () => ExMaker(g.level).grammarQuiz(g)))),
        ]),
      );

  Widget _say(bool good, String text) => Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        decoration: BoxDecoration(color: good ? rightPale : wrongPale, borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          Icon(good ? Icons.check_circle_rounded : Icons.cancel_rounded, color: good ? right : wrong, size: 28),
          const SizedBox(width: 12),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(app.t(good ? 'do_say' : 'dont_say'),
                style: soft.copyWith(color: good ? right : wrong, fontWeight: FontWeight.w700)),
            Text(text,
                style: hanzi(22).copyWith(decoration: good ? null : TextDecoration.lineThrough, decorationColor: wrong)),
          ])),
          if (good) SpeakButton(text),
        ]),
      );
}
