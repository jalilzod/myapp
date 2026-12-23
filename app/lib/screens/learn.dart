import 'package:flutter/material.dart';

import '../content.dart';
import '../exercises.dart';
import '../fun.dart';
import '../state.dart';
import '../theme.dart';
import '../tones.dart';
import 'dictionary.dart';
import 'exam.dart';
import 'grammar.dart';
import 'me.dart';
import 'runner.dart';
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
              ]),
            ),
            const SizedBox(height: 24),
            PillBar(children: [
              for (final l in app.content.levels)
                Pill('HSK $l', on: l == level, onTap: () => setState(() => picked = l)),
            ]),
            const SizedBox(height: 18),
            for (var i = 0; i < units.length; i++)
              PathStop(units[i], place: i, last: i == units.length - 1, isNext: units[i] == next),
            const SizedBox(height: 30),
          ]);
        },
      );

  Widget _header(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final n = DateTime.now().day % _greetings.length;
    return SizedBox(
      height: top + 232,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(
            bottom: -70,
            child: Image.asset(app.dark ? 'assets/art/land_dark.png' : 'assets/art/land_light.png',
                fit: BoxFit.cover, alignment: Alignment.topRight, excludeFromSemantics: true)),
        Positioned.fill(
          bottom: -71,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [.6, 1],
                  colors: [ground.withAlpha(0), ground]),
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
        Positioned(left: 10, bottom: -4, child: Cub(app.quests.every((q) => q.done) ? 'joy' : 'hi', size: 158)),
        Positioned(
          left: 166,
          right: 18,
          bottom: 40,
          child: Panel(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            onTap: () => app.voice.say(_greetings[n]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_greetings[n], style: hanzi(21)),
              const SizedBox(height: 2),
              Text(app.t('hello_$n'), style: soft),
            ]),
          ),
        ),
      ]),
    );
  }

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

/// One stop on the winding road: a plate with the topic's character.
class PathStop extends StatelessWidget {
  const PathStop(this.unit, {super.key, required this.place, required this.last, required this.isNext});
  final Unit unit;
  final int place;
  final bool last, isNext;

  static const _height = 128.0;
  static const _bend = [0.0, .24, 0.0, -.24];
  static double _x(int place, double width) => width * (.5 + _bend[place % 4]);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, x = _x(place, w);
        final n = app.doneIn(unit), full = n == unit.lessons;
        final labelLeft = _bend[place % 4] > 0;
        final label = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: labelLeft ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (isNext)
              Container(
                margin: const EdgeInsets.only(bottom: 4),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(10)),
                child: Text(app.t('start'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: onAccent)),
              ),
            Text(app.tr(unit.t),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: labelLeft ? TextAlign.right : TextAlign.left,
                style: body.copyWith(fontSize: 15, height: 1.25, fontWeight: FontWeight.w700)),
          ],
        );
        return SizedBox(
          height: _height,
          child: Stack(clipBehavior: Clip.none, children: [
            if (!last)
              Positioned.fill(
                  child: CustomPaint(painter: _RoadPainter(x, _x(place + 1, w), _height, full ? gold : line))),
            Positioned(
              left: x - 52,
              top: 12,
              child: SizedBox(
                width: 104,
                height: 104,
                child: Stack(alignment: Alignment.center, children: [
                  CustomPaint(size: const Size(104, 104), painter: _LessonRing(unit.lessons, n, line)),
                  Semantics(
                    label: app.tr(unit.t),
                    child: Press(
                      onTap: () => push(context, UnitScreen(unit)),
                      radius: 50,
                      depth: 6,
                      face: full ? brand : isNext ? accent : surface,
                      edge: full ? brandDeep : isNext ? Color.lerp(accent, Colors.black, .28)! : line,
                      border: full || isNext ? null : line,
                      padding: const EdgeInsets.all(12),
                      child: SizedBox(
                        width: 56,
                        height: 56,
                        child: FittedBox(
                            child: Text(unit.zh,
                                style: brush(34, color: full ? onBrand : isNext ? onAccent : inkSoft))),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            Positioned(
              top: 0,
              height: _height,
              left: labelLeft ? 18 : x + 62,
              right: labelLeft ? w - x + 62 : 14,
              child: IgnorePointer(child: label),
            ),
          ]),
        );
      });
}

class _RoadPainter extends CustomPainter {
  _RoadPainter(this.from, this.to, this.height, this.color);
  final double from, to, height;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final a = Offset(from, height / 2), b = Offset(to, height * 1.5);
    final road = Path()
      ..moveTo(a.dx, a.dy)
      ..cubicTo(a.dx, a.dy + height * .55, b.dx, b.dy - height * .55, b.dx, b.dy);
    final dot = Paint()..color = color;
    for (final m in road.computeMetrics()) {
      for (var d = 62.0; d < m.length - 56; d += 17) {
        final at = m.getTangentForOffset(d);
        if (at != null) canvas.drawCircle(at.position, 4.5, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) => old.color != color || old.from != from || old.to != to;
}

class _LessonRing extends CustomPainter {
  _LessonRing(this.lessons, this.done, this.empty);
  final int lessons, done;
  final Color empty;

  @override
  void paint(Canvas canvas, Size size) {
    const full = 6.28318, start = -1.5708;
    final gap = lessons > 1 ? .2 : 0.0;
    final rect = Offset.zero & size;
    for (var i = 0; i < lessons; i++) {
      canvas.drawArc(
          rect.deflate(5),
          start + full * i / lessons + gap / 2,
          full / lessons - gap,
          false,
          Paint()
            ..color = i < done ? gold : empty
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(_LessonRing old) => old.done != done || old.empty != empty || old.lessons != lessons;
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
              face: brand,
              edge: brandDeep,
              depth: 6,
              radius: 28,
              child: SizedBox(
                height: 150,
                child: Stack(children: [
                  Positioned(
                      right: -8,
                      top: -22,
                      child: Text(unit.zh.characters.first, style: brush(170, color: onBrand.withAlpha(46)))),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(unit.zh, style: brush(38, color: onBrand)),
                          const SizedBox(height: 4),
                          Text(app.tr(unit.t), style: h2.copyWith(color: onBrand)),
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
