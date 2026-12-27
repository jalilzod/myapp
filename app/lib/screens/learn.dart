import 'package:flutter/material.dart';

import '../content.dart';
import '../exercises.dart';
import '../fun.dart';
import '../state.dart';
import '../theme.dart';
import '../tones.dart';
import 'china.dart';
import 'dictionary.dart';
import 'exam.dart';
import 'grammar.dart';
import 'journey.dart';
import 'me.dart';
import 'my_name.dart';
import 'runner.dart';
import 'tone_check.dart';
import 'writing.dart';

const _greetings = ['今天学什么？', '慢慢来，别着急', '你真棒！', '加油，再学一点儿', '好久不见！', '听一听，说一说', '一起学汉语吧'];

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});
  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  int? picked;

  Unit? get _next {
    for (final u in app.content.units) {
      if (app.doneIn(u) < u.lessons) return u;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final next = _next;
          final level = picked ?? next?.level ?? 1;
          final units = app.content.units.where((u) => u.level == level).toList();
          return ListView(padding: EdgeInsets.zero, children: [
            _header(context),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _quests(context),
                if (app.dueWords.isNotEmpty) ...[const SizedBox(height: 12), _review(context)],
                if (app.reminderAt == null && app.done.isNotEmpty) ...[const SizedBox(height: 12), _askReminder(context)],
                if (!app.voice.available) ...[
                  const SizedBox(height: 12),
                  Panel(color: noticePale, child: Text(app.t('no_voice'), style: soft.copyWith(color: ink))),
                ],
                const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(child: _tool(context, '词典', app.t('dictionary'), const DictionaryScreen())),
                    const SizedBox(width: 10),
                    Expanded(child: _tool(context, '语法', app.t('grammar'), const GrammarList())),
                    const SizedBox(width: 10),
                    Expanded(child: _tool(context, '考试', app.t('hsk_test'), const ExamStart())),
                  ]),
                ),
                const SizedBox(height: 10),
                IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(child: _tool(context, '声调', app.t('tone_check'), const ToneCheck())),
                    const SizedBox(width: 10),
                    Expanded(child: _tool(context, '名字', app.t('my_name'), const MyName())),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 24),
            PillBar(children: [
              for (final l in app.content.levels)
                Pill('HSK $l', on: l == level, onTap: () => setState(() => picked = l)),
            ]),
            const SizedBox(height: 18),
            ...journey(context, level, units, next),
            const SizedBox(height: 30),
          ]);
        },
      );

  /// The picture of the day. Tap it to read its story.
  Widget _header(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final n = DateTime.now().day % _greetings.length;
    final story = storyOfTheDay(app.content.articles);
    return SizedBox(
      height: top + 300,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(
          child: Semantics(
            button: true,
            label: '${app.t('story_today')}: ${app.tr(story.t)}',
            child: GestureDetector(onTap: () => push(context, ArticlePage(story)), child: StoryArt(story)),
          ),
        ),
        Positioned.fill(
          bottom: -1,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, .3, .62, 1],
                    colors: [const Color(0x730B1130), const Color(0x000B1130), const Color(0x4D0B1130), ground]),
              ),
            ),
          ),
        ),
        Positioned(
          top: top + 14,
          left: 18,
          child: Row(children: [
            _chip(Icons.local_fire_department_rounded, flame, '${app.streak} ${app.t('days')}'),
            const SizedBox(width: 8),
            _chip(Icons.translate_rounded, brand, '${app.learnedWords}'),
          ]),
        ),
        Positioned(
          left: 18,
          right: 18,
          top: top + 70,
          child: IgnorePointer(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(20)),
                child: Text(app.t('story_today'),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: night)),
              ),
              const SizedBox(height: 8),
              Text(story.zh,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: brush(44, color: Colors.white).copyWith(shadows: _shade)),
              Text(app.tr(story.t),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white, shadows: _shade)),
            ]),
          ),
        ),
        Positioned(
          left: 18,
          right: 18,
          bottom: 14,
          child: Panel(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 12),
            onTap: () => app.voice.say(_greetings[n]),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_greetings[n], style: hanzi(21)),
                  const SizedBox(height: 2),
                  Text(app.t('hello_$n'), style: soft),
                ]),
              ),
              Icon(Icons.volume_up_rounded, color: brand),
            ]),
          ),
        ),
      ]),
    );
  }

  static const _shade = [Shadow(color: Color(0xB30B1130), blurRadius: 12)];

  Widget _chip(IconData icon, Color color, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(30)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 5),
          Text(text, style: body.copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
      );

  Widget _quests(BuildContext context) {
    final q = app.quests;
    final n = q.where((x) => x.done).length;
    return Panel(
      onTap: () => showModalBottomSheet<void>(
        context: context,
        backgroundColor: surface,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(app.t('quests'), style: h1),
              const SizedBox(height: 12),
              const QuestList(),
              const SizedBox(height: 16),
              BigButton(app.t('done'), onPressed: () => Navigator.of(context).pop()),
            ]),
          ),
        ),
      ),
      child: Row(children: [
        Ring(share: n / q.length, child: Text('$n/${q.length}', style: body.copyWith(fontWeight: FontWeight.w900))),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(app.t('quests'), style: h2),
            const SizedBox(height: 2),
            Text(n == q.length ? app.t('quests_done') : app.t('quest_${q.firstWhere((x) => !x.done).id}'), style: soft),
          ]),
        ),
        Text('福', style: brush(38, color: n == q.length ? accent : gold)),
      ]),
    );
  }

  /// Shown once, after the first finished lesson.
  Widget _askReminder(BuildContext context) => Panel(
        color: noticePale,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Cub('sleep', size: 72, pop: false),
            const SizedBox(width: 12),
            Expanded(child: Text(app.t('reminder_ask'), style: body)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: QuietButton(app.t('no'), onPressed: () => app.setReminder(-1))),
            const SizedBox(width: 10),
            Expanded(child: BigButton(app.t('yes'), onPressed: () => pickReminder(context))),
          ]),
        ]),
      );

  Widget _review(BuildContext context) => Press(
        face: brand,
        edge: brandDeep,
        padding: const EdgeInsets.all(16),
        onTap: () => push(
            context,
            Runner(
                title: app.t('review'),
                kind: 'review',
                ref: 'review',
                make: () => ExMaker(1).review(app.dueWords.take(20).toList()))),
        child: Row(children: [
          Icon(Icons.replay_rounded, color: onBrand, size: 32),
          const SizedBox(width: 14),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(app.t('review'), style: h2.copyWith(color: onBrand)),
            Text('${app.dueWords.length} ${app.t('words_due')}', style: soft.copyWith(color: onBrand)),
          ])),
          Icon(Icons.chevron_right_rounded, color: onBrand, size: 30),
        ]),
      );

  Widget _tool(BuildContext context, String zh, String label, Widget page) => Panel(
        padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
        onTap: () => push(context, page),
        child: Column(children: [
          Text(zh, style: brush(30, color: brand)),
          const SizedBox(height: 4),
          Text(label,
              textAlign: TextAlign.center,
              style: soft.copyWith(fontSize: 13, color: ink, fontWeight: FontWeight.w700)),
        ]),
      );
}

class UnitScreen extends StatelessWidget {
  const UnitScreen(this.unit, {super.key});
  final Unit unit;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: ListenableBuilder(
          listenable: app,
          builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 32), children: [
            Press(
              face: levelColor(unit.level),
              edge: Color.lerp(levelColor(unit.level), Colors.black, .35)!,
              depth: 6,
              radius: 28,
              child: SizedBox(
                height: 150,
                child: Stack(children: [
                  Positioned(
                      right: -14, top: -10, child: Icon(unitIcon(unit), size: 150, color: const Color(0x40FFFFFF))),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(unit.zh, style: brush(38, color: Colors.white)),
                          const SizedBox(height: 4),
                          Text(app.tr(unit.t), style: h2.copyWith(color: Colors.white)),
                        ]),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < unit.lessons; i++)
              Padding(padding: const EdgeInsets.only(bottom: 10), child: _lesson(context, i)),
            const SizedBox(height: 4),
            QuietButton(app.t('write_chars'),
                icon: Icons.draw_rounded,
                onPressed: () => push(
                    context,
                    WritingScreen(
                        chars: unit.words.map((w) => w.id).join().split('').toSet().toList(), ref: 'write'))),
            const SizedBox(height: 26),
            Text(app.t('words'), style: h2),
            const SizedBox(height: 6),
            for (final w in unit.words) WordRow(w),
            const SizedBox(height: 22),
            Text(app.t('sentences'), style: h2),
            const SizedBox(height: 10),
            for (final s in unit.sentences) SentenceRow(s),
          ]),
        ),
      );

  Widget _lesson(BuildContext context, int i) {
    final isDone = app.done.contains('${unit.id}:$i');
    return Panel(
      onTap: () => push(
          context,
          Runner(
              title: app.tr(unit.t),
              kind: 'unit',
              ref: '${unit.id}:$i',
              make: () => ExMaker(unit.level).lesson(unit, i))),
      child: Row(children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: isDone ? gold : accent, shape: BoxShape.circle),
          child: Icon(isDone ? Icons.check_rounded : Icons.play_arrow_rounded,
              color: isDone ? night : onAccent, size: 30),
        ),
        const SizedBox(width: 14),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${app.t('lesson')} ${i + 1}', style: h2),
          Text(unit.lessonWords(i).map((w) => w.id).join('  '), style: hanzi(17, color: inkSoft)),
        ])),
      ]),
    );
  }
}

class WordRow extends StatelessWidget {
  const WordRow(this.word, {super.key});
  final Word word;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => push(context, WordPage(word)),
        child: Container(
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: line))),
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            Expanded(
                flex: 5,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(word.id, style: hanzi(27)),
                  const SizedBox(height: 3),
                  PinyinTones(word.py, fontSize: 14, align: WrapAlignment.start),
                ])),
            Expanded(flex: 6, child: Text(app.tr(word.t), style: body)),
            SpeakButton(word.id),
          ]),
        ),
      );
}

class SentenceRow extends StatelessWidget {
  const SentenceRow(this.sentence, {super.key});
  final Sentence sentence;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Panel(
          child: Row(children: [
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(sentence.text, style: hanzi(23)),
              Text(sentence.py, style: soft.copyWith(color: brand)),
              const SizedBox(height: 4),
              Text(app.tr(sentence.t), style: body),
            ])),
            Column(children: [
              SpeakButton(sentence.text),
              SpeakButton(sentence.text, slow: true, size: 22),
            ]),
          ]),
        ),
      );
}
