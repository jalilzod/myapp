import 'dart:async';

import 'package:flutter/material.dart';

import '../exam_look.dart';
import '../mock.dart';
import '../state.dart';
import '../theme.dart';

const _sectionNames = {'listen': 'listening', 'read': 'reading', 'write': 'writing_part'};

/// The papers of the CSCA by their Chinese names.
const cscaNames = {101: '数学', 102: '物理', 103: '化学', 104: '文科中文', 105: '理科中文'};
String mockName(int level) => level > 100 ? app.t('csca_$level') : 'HSK $level';
String _title(Mock m) => m.csca ? 'CSCA · ${mockName(m.level)}' : 'HSK ${m.level} · ${app.t('mock_test')} ${m.paper}';
String _partName(Mock m, MockSection s) => m.csca ? mockName(m.level) : app.t(_sectionNames[s.kind]!);

/// Maths, physics and chemistry come in Chinese and in English, like the real exam.
final mockEnglish = ValueNotifier(true);

class _LanguageSwitch extends StatelessWidget {
  const _LanguageSwitch();
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: mockEnglish,
        builder: (context, english, _) => Semantics(
          button: true,
          label: english ? '中文' : 'English',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => mockEnglish.value = !english,
            child: SizedBox(
              height: 48,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (final (name, on) in [('中', !english), ('EN', english)])
                  Container(
                    width: 34,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: on ? brandPale : null, borderRadius: BorderRadius.circular(8)),
                    child: Text(name,
                        style: hanzi(name == '中' ? 18 : 14, color: on ? brand : inkSoft, weight: FontWeight.w700)),
                  ),
              ]),
            ),
          ),
        ),
      );
}

String _letter(int i) => String.fromCharCode(65 + i);

/// The front page of one mock exam.
class MockIntro extends StatefulWidget {
  const MockIntro({super.key, required this.level});
  final int level;
  @override
  State<MockIntro> createState() => _MockIntroState();
}

class _MockIntroState extends State<MockIntro> {
  int get level => widget.level;
  int? paper;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Mock>>(
        future: Mock.load(),
        builder: (context, snap) {
          if (!snap.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
          final all = snap.data!.where((m) => m.level == level).toList();
          // Opens with the first test that is not done yet.
          paper ??= all.firstWhere((m) => app.mockBest(level, m.paper).isEmpty, orElse: () => all.first).paper;
          final mock = all.firstWhere((m) => m.paper == paper);
          return ListenableBuilder(listenable: app, builder: (context, _) => _page(context, mock, all));
        },
      );

  Widget _page(BuildContext context, Mock mock, List<Mock> all) {
    final best = app.mockBest(level, mock.paper);
    final sum = best.values.fold(0, (a, b) => a + b);
    return PhoneBar(
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white),
        body: ListView(padding: EdgeInsets.zero, children: [
          SizedBox(
            height: 330,
            child: Stack(fit: StackFit.expand, children: [
              ShadedPhoto(examPhoto(level), fadeTo: ground),
              Positioned(
                left: 24,
                right: 24,
                bottom: 70,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(mock.csca ? 'CSCA' : app.t('mock_title').toUpperCase(), style: capital(Colors.white)),
                  if (mock.csca) ...[
                    Text(cscaNames[level]!, style: hanzi(52, color: Colors.white, weight: FontWeight.w700)),
                    Text(mockName(level), style: h2.copyWith(color: Colors.white)),
                  ] else
                    Text('HSK $level',
                        style: const TextStyle(fontSize: 64, height: 1.1, fontWeight: FontWeight.w900, color: Colors.white)),
                ]),
              ),
            ]),
          ),
          Transform.translate(
            offset: const Offset(0, -44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Flat(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: IntrinsicHeight(
                    child: Row(children: [
                      _fact('${mock.count}', app.t('mock_questions')),
                      VerticalDivider(width: 1, color: line),
                      _fact('${mock.minutes}', app.t('min')),
                      if (best.isNotEmpty) ...[
                        VerticalDivider(width: 1, color: line),
                        _fact('$sum', '/ ${best.length * 100}'),
                      ],
                    ]),
                  ),
                ),
                if (all.length > 1) ...[
                  const SizedBox(height: 14),
                  Row(children: [
                    for (final m in all) ...[
                      if (m != all.first) const SizedBox(width: 10),
                      Expanded(
                        child: Flat(
                          onTap: () => setState(() => paper = m.paper),
                          on: m == mock,
                          edge: m == mock ? ink : line,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(children: [
                            Text('${app.t('mock_test')} ${m.paper}', style: h2.copyWith(color: m == mock ? ink : inkSoft)),
                            if (app.mockBest(level, m.paper).length == m.sections.length) ...[
                              const SizedBox(width: 6),
                              Icon(Icons.check_circle_rounded, size: 18, color: right),
                            ],
                          ])),
                        ),
                      ),
                    ],
                  ]),
                ],
                const SizedBox(height: 20),
                Text(app.t(mock.csca ? 'csca_about' : 'mock_about'), style: body.copyWith(color: inkSoft)),
                if (mock.csca) ...[
                  const SizedBox(height: 14),
                  Text(app.t(mock.twoLanguages ? 'csca_both' : 'csca_only_zh'), style: body),
                ] else ...[
                  const SizedBox(height: 28),
                  Text(app.t('mock_one_part').toUpperCase(), style: capital(inkSoft)),
                  const SizedBox(height: 4),
                ],
                for (final (i, s) in mock.csca ? const <(int, MockSection)>[] : mock.sections.indexed)
                  InkWell(
                    onTap: () => push(context, MockExam(mock: mock, sections: [s])),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: line))),
                      child: Row(children: [
                        SizedBox(width: 38, child: Text('0${i + 1}', style: soft.copyWith(fontWeight: FontWeight.w700))),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(app.t(_sectionNames[s.kind]!), style: h2),
                            const SizedBox(height: 2),
                            Text('${s.questions.length} ${app.t('mock_questions')} · ${s.minutes} ${app.t('min')}',
                                style: soft),
                          ]),
                        ),
                        if (best[s.kind] != null)
                          Text('${best[s.kind]}', style: h2.copyWith(color: best[s.kind]! >= 60 ? right : accent)),
                        const SizedBox(width: 6),
                        Icon(Icons.chevron_right_rounded, color: inkSoft),
                      ]),
                    ),
                  ),
              ]),
            ),
          ),
        ]),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
            child: Solid(app.t(mock.csca ? 'csca_start' : 'mock_whole'), onPressed: () => push(context, MockExam(mock: mock, sections: mock.sections))),
          ),
        ),
      ),
    );
  }

  Widget _fact(String number, String name) => Expanded(
        child: Column(children: [
          Text(number, style: h1.copyWith(height: 1.1)),
          const SizedBox(height: 2),
          Text(name, style: soft, textAlign: TextAlign.center),
        ]),
      );
}

/// The exam itself: a clock for every part, no hints, answers only at the end.
class MockExam extends StatefulWidget {
  const MockExam({super.key, required this.mock, required this.sections});
  final Mock mock;
  final List<MockSection> sections;
  @override
  State<MockExam> createState() => _MockExamState();
}

class _MockExamState extends State<MockExam> {
  final answers = MockAnswers();
  int part = 0, page = 0, left = 0;
  bool running = false, finished = false;
  DateTime? _ends;
  Timer? _timer;
  int _line = -1, _last = 0; // what is being played
  bool _heard = false;

  MockSection get section => widget.sections[part];
  List<MockQ> get questions => section.pages[page];
  bool get listening => section.kind == 'listen';

  @override
  void dispose() {
    _timer?.cancel();
    app.voice.stop();
    super.dispose();
  }

  void _start() {
    // The clock follows the real time, also when the phone was asleep.
    _ends = DateTime.now().add(Duration(minutes: section.minutes));
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => left = _ends!.difference(DateTime.now()).inSeconds);
      if (left <= 0) _endPart();
    });
    setState(() {
      running = true;
      page = 0;
      left = section.minutes * 60;
    });
    _play();
  }

  Future<void> _play() async {
    if (!listening) return;
    final now = page, at = part;
    final lines = mockLines(widget.mock, questions);
    setState(() {
      _line = -1;
      _last = lines.length;
      _heard = false;
    });
    final end = await app.voice.play(lines, onLine: (i) {
      if (mounted && now == page && at == part) setState(() => _line = i);
    });
    if (mounted && end && now == page && at == part) setState(() => _heard = true);
  }

  void _go(int to) {
    FocusManager.instance.primaryFocus?.unfocus();
    app.voice.stop();
    setState(() => page = to);
    _play();
  }

  Future<void> _next() async {
    if (page + 1 < section.pages.length) return _go(page + 1);
    final open = section.questions.where((q) => !answers.given(q)).length;
    if (open > 0) {
      final go = await _ask('mock_open', app.t('mock_open_about').replaceAll('%', '$open'), 'mock_finish_part');
      if (!go || !mounted || !running) return;
    }
    _endPart();
  }

  Future<bool> _ask(String title, String about, String yes) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(app.t(title)),
          content: Text(about),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(app.t(yes))),
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(app.t('stay'))),
          ],
        ),
      ) ??
      false;

  void _endPart() {
    if (!running) return;
    _timer?.cancel();
    app.voice.stop();
    FocusManager.instance.primaryFocus?.unfocus();
    final s = section, score = answers.score(s);
    if (score != null) {
      unawaited(app.finish('test', 'mock${widget.mock.level}${widget.mock.paper == 1 ? '' : '.${widget.mock.paper}'}-${s.kind}', answers.right(s), answers.marked(s)));
      unawaited(app.saveMock(widget.mock.level, widget.mock.paper, {s.kind: score}));
    }
    setState(() {
      running = false;
      if (part + 1 < widget.sections.length) {
        part++;
        page = 0;
      } else {
        finished = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) => finished
      ? MockReport(mock: widget.mock, sections: widget.sections, answers: answers)
      : PopScope(
          canPop: !running && part == 0,
          onPopInvokedWithResult: (popped, _) async {
            if (popped) return;
            final nav = Navigator.of(context);
            if (await _ask('leave_title', app.t('mock_leave'), 'leave') && mounted) nav.pop();
          },
          child: running ? _question() : _door(),
        );

  /// The page before each part.
  Widget _door() => PhoneBar(
        child: Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: Colors.black,
          appBar: AppBar(
              backgroundColor: Colors.transparent, foregroundColor: Colors.white, title: Text(_title(widget.mock), style: h2.copyWith(color: Colors.white))),
          body: Stack(fit: StackFit.expand, children: [
            ShadedPhoto(examPhoto(widget.mock.level), bottom: .94),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 90, 24, 20),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (widget.sections.length > 1)
                              Text('${part + 1} / ${widget.sections.length}', style: capital(Colors.white70, size: 14)),
                            const SizedBox(height: 6),
                            Text(_partName(widget.mock, section),
                                style: h1.copyWith(fontSize: widget.mock.csca ? 34 : 42, height: 1.15, color: Colors.white)),
                            const SizedBox(height: 8),
                            Text(
                                '${section.questions.length} ${app.t('mock_questions')} · ${section.minutes} ${app.t('min')}',
                                style: h2.copyWith(color: Colors.white)),
                            const SizedBox(height: 14),
                            Text(
                                app.t(switch (section.kind) {
                                  'listen' => widget.mock.times == 2 ? 'mock_listen_twice' : 'mock_listen_once',
                                  'read' => 'mock_read_about',
                                  _ => 'mock_write_about',
                                }),
                                style: body.copyWith(color: Colors.white.withValues(alpha: .85))),
                            const SizedBox(height: 26),
                            Solid(app.t('start'), onPhoto: true, onPressed: _start),
                          ]),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );

  Widget _question() {
    final a = questions.first.number, b = questions.last.number;
    return Scaffold(
      appBar: AppBar(
        title: widget.mock.csca
            ? Text(cscaNames[widget.mock.level]!, style: hanzi(22, weight: FontWeight.w700))
            : Text(_partName(widget.mock, section), style: h2),
        actions: [if (widget.mock.twoLanguages) const _LanguageSwitch(), Center(child: ExamClock(left))],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: Thread((page + 1) / section.pages.length),
        ),
      ),
      body: SafeArea(
        child: ListView(key: ValueKey('$part-$page'), padding: const EdgeInsets.fromLTRB(20, 18, 20, 24), children: [
          Text(app.t('rule_${questions.first.rule}'), style: soft),
          if (listening) ...[
            const SizedBox(height: 16),
            SoundBars(share: _heard ? 1 : _last == 0 ? 0 : (_line + 1) / _last, playing: !_heard),
          ],
          const SizedBox(height: 18),
          MockPage(
            mock: widget.mock,
            questions: questions,
            answers: answers,
            onChange: () => setState(() {}),
          ),
        ]),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(color: ground, border: Border(top: BorderSide(color: line))),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 10, 20, 10 + MediaQuery.viewInsetsOf(context).bottom),
            child: Row(children: [
              if (!listening)
                IconButton(
                    tooltip: app.t('back'),
                    onPressed: page == 0 ? null : () => _go(page - 1),
                    icon: const Icon(Icons.arrow_back_rounded)),
              TextButton(
                onPressed: listening ? null : _overview,
                child: Text('${a == b ? a : '$a–$b'} / ${widget.mock.count}',
                    style: h2.copyWith(fontSize: 17, color: listening ? inkSoft : brand)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Solid(app.t(page + 1 < section.pages.length ? 'next' : 'mock_finish_part'), onPressed: _next),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  void _overview() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(app.t('mock_jump'), style: h2),
              const SizedBox(height: 14),
              _Numbers(
                questions: section.questions,
                face: (q) => answers.given(q) ? brand : surface,
                text: (q) => answers.given(q) ? onBrand : ink,
                onTap: (q) {
                  Navigator.of(context).pop();
                  _go(section.pages.indexWhere((p) => p.contains(q)));
                },
              ),
            ]),
          ),
        ),
      );
}

/// Everything that is heard on one page, in the right order.
List<(String, bool, int)> mockLines(Mock mock, List<MockQ> page, {bool once = false}) {
  List<(String, bool, int)> say(List<MockLine> lines, int first) => [
        for (final (i, l) in lines.indexed)
          for (final (j, p) in l.parts.indexed)
            (p, l.who == 'B', j > 0 ? 200 : l.who == 'Q' ? 1200 : i == 0 ? first : 450),
      ];
  final shared = page.first.group == null ? const <MockLine>[] : mock.groups[page.first.group!].audio;
  final times = once ? 1 : mock.times;
  return [
    for (var t = 0; t < (shared.isEmpty ? 0 : times); t++) ...say(shared, t == 0 ? 700 : 1800),
    for (final q in page)
      for (var t = 0; t < times; t++) ...say(q.audio, t == 0 ? (q == page.first ? 700 : 6000) : 1800),
  ];
}

/// The questions of one page. With [reveal] it shows what was right.
class MockPage extends StatelessWidget {
  const MockPage(
      {super.key, required this.mock, required this.questions, required this.answers, this.onChange, this.reveal = false});
  final Mock mock;
  final List<MockQ> questions;
  final MockAnswers answers;
  final VoidCallback? onChange;
  final bool reveal;

  @override
  Widget build(BuildContext context) {
    final first = questions.first;
    final shared = first.group == null ? null : mock.groups[first.group!].text;
    final bank = first.bank == null ? null : mock.banks[first.bank!];
    // Several questions with the same answers: the answers once, then only letters.
    final once = bank != null && (questions.length > 1 || shared != null);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (shared != null)
        Flat(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final p in shared.words == null ? shared.text.split('\n') : [shared.text])
              Padding(padding: const EdgeInsets.only(bottom: 6), child: MockWords(MockText(p, shared.words), size: 20)),
          ]),
        ),
      if (once) ...[
        const SizedBox(height: 14),
        for (final (i, o) in bank.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _Tag(_letter(i)),
              const SizedBox(width: 10),
              Expanded(child: MockWords(o, size: 19)),
            ]),
          ),
      ],
      for (final q in questions) ...[
        if (questions.length > 1 || shared != null) const SizedBox(height: 20),
        _one(context, q, once),
      ],
    ]);
  }

  Widget _one(BuildContext context, MockQ q, bool letters) {
    final options = mock.choices(q);
    final pictures = options.isNotEmpty && options.first.isPicture;
    void pick(int i) {
      answers.picks[q.number] = i;
      onChange?.call();
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text('${q.number}', style: h2.copyWith(color: inkSoft)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: q.prompt == null ? const SizedBox(height: 24) : MockWords(q.prompt!, size: q.free && q.length > 0 ? 19 : 22),
        ),
      ]),
      if (q.prompt2 != null) Padding(padding: const EdgeInsets.only(top: 10), child: MockWords(q.prompt2!, size: 21)),
      if (q.pictures.length == 1)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Center(child: SizedBox(width: 230, child: _Photo(q.pictures.first))),
        ),
      if (q.pictures.length > 1)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            children: [
              for (final (i, p) in q.pictures.indexed)
                Stack(fit: StackFit.expand, children: [
                  _Photo(p),
                  Positioned(left: 8, top: 8, child: _Tag('${i + 1}')),
                ]),
            ],
          ),
        ),
      const SizedBox(height: 14),
      if (q.write != null || q.free)
        _Answer(q: q, answers: answers, onChange: onChange, reveal: reveal)
      else if (letters)
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < options.length; i++)
            Semantics(
              button: true,
              selected: answers.picks[q.number] == i,
              child: GestureDetector(
                onTap: reveal ? null : () => pick(i),
                child: _Tag(_letter(i), size: 46, face: _face(q, i), text: _ink(q, i), border: _edge(q, i)),
              ),
            ),
        ])
      else if (pictures)
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            for (final (i, o) in options.indexed)
              Semantics(
                button: true,
                selected: answers.picks[q.number] == i,
                label: _letter(i),
                child: GestureDetector(
                  onTap: reveal ? null : () => pick(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                        border: Border.all(color: _edge(q, i) == line ? Colors.transparent : _edge(q, i), width: 2.5),
                        borderRadius: BorderRadius.circular(18)),
                    child: Stack(fit: StackFit.expand, children: [
                      _Photo(o.picture),
                      Positioned(left: 6, top: 6, child: _Tag(_letter(i), face: _face(q, i), text: _ink(q, i))),
                    ]),
                  ),
                ),
              ),
          ],
        )
      else
        for (final (i, o) in options.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Flat(
              onTap: reveal ? null : () => pick(i),
              on: _edge(q, i) != line,
              face: _face(q, i),
              edge: _edge(q, i),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(children: [
                _Tag(_letter(i),
                    round: true,
                    face: _edge(q, i) == line ? Colors.transparent : _edge(q, i),
                    text: _edge(q, i) == line ? inkSoft : ground,
                    border: _edge(q, i)),
                const SizedBox(width: 14),
                Expanded(child: MockWords(o, size: 20)),
              ]),
            ),
          ),
    ]);
  }

  Color _face(MockQ q, int i) => reveal && i == q.answer
      ? rightPale
      : answers.picks[q.number] == i
          ? (reveal ? wrongPale : brandPale)
          : surface;
  Color _edge(MockQ q, int i) => reveal && i == q.answer
      ? right
      : answers.picks[q.number] == i
          ? (reveal ? wrong : brand)
          : line;
  Color _ink(MockQ q, int i) => reveal && i == q.answer
      ? right
      : answers.picks[q.number] == i
          ? (reveal ? wrong : brand)
          : ink;
}

class _Photo extends StatelessWidget {
  const _Photo(this.name);
  final String name;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AspectRatio(aspectRatio: 1, child: Image.asset('assets/exam/$name.webp', fit: BoxFit.cover)),
      );
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, {this.size = 28, this.face, this.text, this.border, this.round = false});
  final String label;
  final double size;
  final Color? face;
  final Color? text;
  final Color? border;
  final bool round;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: face ?? brandPale,
            borderRadius: BorderRadius.circular(size * (round ? .5 : .3)),
            border: border == null ? null : Border.all(color: border!, width: 1.5)),
        child: Text(label, style: TextStyle(fontSize: size * .52, height: 1.1, fontWeight: FontWeight.w700, color: text ?? brand)),
      );
}

/// Chinese text, with pinyin above every word when there is some.
class MockWords extends StatelessWidget {
  const MockWords(this.text, {super.key, this.size = 21});
  final MockText text;
  final double size;

  @override
  Widget build(BuildContext context) {
    final words = text.words;
    if (text.english != null) {
      return ValueListenableBuilder(
        valueListenable: mockEnglish,
        builder: (context, english, _) => FormulaText(english ? text.english! : text.text, size: size),
      );
    }
    if (words == null) return Text(text.text, style: hanzi(size).copyWith(height: 1.45));
    return Wrap(crossAxisAlignment: WrapCrossAlignment.end, runSpacing: 6, children: [
      for (final w in words)
        Padding(
          padding: const EdgeInsets.only(right: 5),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(w[1], style: soft.copyWith(fontSize: size * .6, height: 1.2)),
            Text('${w[3]}${w[0]}${w[2]}', style: hanzi(size)),
          ]),
        ),
    ]);
  }
}

/// Text with raised and lowered signs: x^{2}, H_{2}O. A formula never breaks in the middle.
class FormulaText extends StatelessWidget {
  const FormulaText(this.text, {super.key, this.size = 20});
  final String text;
  final double size;

  static final _formula = RegExp(r'(?:[^\s\u3000-\uffef^_{}]|[\^_]\{[^}]*\})*[\^_]\{[^}]*\}(?:[^\s\u3000-\uffef^_{}]|[\^_]\{[^}]*\})*');
  static final _sign = RegExp(r'([\^_])\{([^}]*)\}');

  List<InlineSpan> _signs(String part, TextStyle style) {
    final out = <InlineSpan>[];
    var at = 0;
    for (final m in _sign.allMatches(part)) {
      if (m.start > at) out.add(TextSpan(text: part.substring(at, m.start)));
      out.add(WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Transform.translate(
          offset: Offset(0, style.fontSize! * (m[1] == '^' ? -.38 : .16)),
          child: Text(m[2]!, textScaler: TextScaler.noScaling, style: style.copyWith(fontSize: style.fontSize! * .68)),
        ),
      ));
      at = m.end;
    }
    if (at < part.length) out.add(TextSpan(text: part.substring(at)));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final chinese = RegExp(r'[\u3400-\u9fff]').hasMatch(text);
    final style = chinese
        ? hanzi(size).copyWith(height: 1.5)
        : body.copyWith(fontSize: size * .92, height: 1.45, color: ink, fontWeight: FontWeight.w500, fontFamilyFallback: const ['WenKai']);
    final spans = <InlineSpan>[];
    var at = 0;
    for (final m in _formula.allMatches(text)) {
      if (m.start > at) spans.add(TextSpan(text: text.substring(at, m.start)));
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Text.rich(TextSpan(children: _signs(m[0]!, style)), textScaler: TextScaler.noScaling, style: style),
      ));
      at = m.end;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    return Text.rich(TextSpan(children: spans), style: style, semanticsLabel: text.replaceAll(RegExp(r'[\^_{}]'), ''));
  }
}

/// A written answer: one character or a longer text.
class _Answer extends StatefulWidget {
  const _Answer({required this.q, required this.answers, required this.onChange, required this.reveal});
  final MockQ q;
  final MockAnswers answers;
  final VoidCallback? onChange;
  final bool reveal;
  @override
  State<_Answer> createState() => _AnswerState();
}

class _AnswerState extends State<_Answer> {
  late final text = TextEditingController(text: widget.answers.texts[widget.q.number] ?? '');

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.q;
    if (widget.reveal) {
      final ok = widget.answers.ok(q);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(app.t('mock_yours'), style: soft),
        const SizedBox(height: 4),
        Text(text.text.trim().isEmpty ? '—' : text.text.trim(),
            style: hanzi(q.write == null ? 19 : 34, color: ok == null ? ink : ok ? right : wrong).copyWith(height: 1.45)),
        const SizedBox(height: 14),
        Text(app.t(q.free ? 'mock_example' : 'mock_right'), style: soft),
        const SizedBox(height: 4),
        Flat(
          face: rightPale,
          edge: right,
          child: Text(q.write ?? q.model!, style: hanzi(q.write == null ? 19 : 34).copyWith(height: 1.45)),
        ),
        if (q.free) ...[
          const SizedBox(height: 14),
          Text(app.t('mock_check_title'), style: h2),
          const SizedBox(height: 4),
          Text(app.t(q.length == 0 ? 'mock_check_sentence' : 'mock_check_text'), style: body),
        ],
      ]);
    }
    final n = RegExp(r'[\u3400-\u9fff]').allMatches(text.text).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
      TextField(
        controller: text,
        minLines: q.length > 0 ? 7 : 1,
        maxLines: q.length > 0 ? 16 : q.free ? 3 : 1,
        textAlign: q.write == null ? TextAlign.start : TextAlign.center,
        autocorrect: false,
        style: hanzi(q.write == null ? 20 : 32).copyWith(height: 1.45),
        decoration: InputDecoration(
          hintText: app.t(q.write == null ? 'mock_write_here' : 'mock_one_character'),
          hintStyle: soft,
        ),
        onChanged: (v) {
          widget.answers.texts[q.number] = v;
          setState(() {});
          widget.onChange?.call();
        },
      ),
      if (q.length > 0)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('$n / ${q.length}', style: h2.copyWith(color: n >= q.length ? right : inkSoft)),
        ),
    ]);
  }
}

/// Small numbered squares, one for each question.
class _Numbers extends StatelessWidget {
  const _Numbers({required this.questions, required this.face, required this.text, required this.onTap});
  final List<MockQ> questions;
  final Color Function(MockQ) face;
  final Color Function(MockQ) text;
  final void Function(MockQ) onTap;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final q in questions)
          Semantics(
            button: true,
            child: GestureDetector(
              onTap: () => onTap(q),
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: face(q),
                    borderRadius: BorderRadius.circular(10),
                    border: face(q) == surface ? Border.all(color: line) : null),
                child: Text('${q.number}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: text(q))),
              ),
            ),
          ),
      ]);
}

/// The result: a score for each part and every question to look at again.
class MockReport extends StatelessWidget {
  const MockReport({super.key, required this.mock, required this.sections, required this.answers});
  final Mock mock;
  final List<MockSection> sections;
  final MockAnswers answers;

  @override
  Widget build(BuildContext context) {
    final scores = [for (final s in sections) answers.score(s)];
    final marked = scores.whereType<int>().toList();
    final sum = marked.fold(0, (a, b) => a + b), full = marked.length * 100;
    final passed = full > 0 && sum * 10 >= full * 6;
    final open = [for (final s in sections) ...s.questions.where((q) => answers.ok(q) != true)];
    return Scaffold(
      appBar: AppBar(title: Text(_title(mock), style: h2)),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 28), children: [
        if (full > 0) ...[
          Center(child: ScoreRing(sum, full)),
          const SizedBox(height: 18),
          Text(app.t(passed ? 'mock_pass' : 'mock_fail'), style: body, textAlign: TextAlign.center),
          const SizedBox(height: 26),
        ],
        for (final (i, s) in sections.indexed) ...[
          Flat(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              PartScore(
                name: _partName(mock, s),
                score: scores[i],
                note: [
                  if (scores[i] != null) '${app.t('mock_right_count')}: ${answers.right(s)} / ${answers.marked(s)}',
                  if (s.questions.any((q) => q.free)) app.t('mock_free'),
                ].join('\n'),
              ),
              const SizedBox(height: 14),
              _Numbers(
                questions: s.questions,
                face: (q) => switch (answers.ok(q)) { true => rightPale, false => wrongPale, _ => noticePale },
                text: (q) => switch (answers.ok(q)) { true => right, false => wrong, _ => ink },
                onTap: (q) => push(context,
                    MockReview(mock: mock, answers: answers, questions: s.questions, at: s.questions.indexOf(q))),
              ),
            ]),
          ),
          const SizedBox(height: 14),
        ],
        const SizedBox(height: 6),
        if (open.isNotEmpty) ...[
          Solid(app.t('mock_mistakes'),
              onPressed: () => push(context, MockReview(mock: mock, answers: answers, questions: open, at: 0))),
          const SizedBox(height: 12),
        ],
        Solid(app.t('done'), quiet: true, onPressed: () => Navigator.of(context).pop()),
      ]),
    );
  }
}

/// One question again: what was said, the right answer and your answer.
class MockReview extends StatefulWidget {
  const MockReview({super.key, required this.mock, required this.answers, required this.questions, required this.at});
  final Mock mock;
  final MockAnswers answers;
  final List<MockQ> questions;
  final int at;
  @override
  State<MockReview> createState() => _MockReviewState();
}

class _MockReviewState extends State<MockReview> {
  late int at = widget.at;

  @override
  void dispose() {
    app.voice.stop();
    super.dispose();
  }

  void _go(int to) {
    app.voice.stop();
    setState(() => at = to);
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.questions[at];
    final shared = q.group == null ? const <MockLine>[] : widget.mock.groups[q.group!].audio;
    final heard = [...shared, ...q.audio];
    return Scaffold(
      appBar: AppBar(
        title: Text('${at + 1} / ${widget.questions.length}', style: h2),
        actions: [if (widget.mock.twoLanguages) const _LanguageSwitch(), const SizedBox(width: 12)],
      ),
      body: ListView(key: ValueKey(q.number), padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
        if (heard.isNotEmpty) ...[
          Flat(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(app.t('mock_heard'), style: soft)),
                IconButton(
                  tooltip: app.t('listen'),
                  color: brand,
                  onPressed: () => app.voice.play(mockLines(widget.mock, [q], once: true)),
                  icon: const Icon(Icons.volume_up_rounded),
                ),
              ]),
              for (final l in heard)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('${switch (l.who) { 'A' => '女', 'B' => '男', _ => '问' }}：${l.text}',
                      style: hanzi(19, color: l.who == 'Q' ? brand : ink).copyWith(height: 1.45)),
                ),
            ]),
          ),
          const SizedBox(height: 18),
        ],
        MockPage(mock: widget.mock, questions: [q], answers: widget.answers, reveal: true),
        if (q.solution != null) ...[
          const SizedBox(height: 10),
          Text(app.t('csca_solution'), style: soft),
          const SizedBox(height: 6),
          Flat(child: MockWords(q.solution!, size: 18)),
        ],
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(children: [
            Expanded(child: Solid(app.t('back'), quiet: true, onPressed: at == 0 ? null : () => _go(at - 1))),
            const SizedBox(width: 12),
            Expanded(
              child: at + 1 < widget.questions.length
                  ? Solid(app.t('next'), onPressed: () => _go(at + 1))
                  : Solid(app.t('done'), onPressed: () => Navigator.of(context).pop()),
            ),
          ]),
        ),
      ),
    );
  }
}
