import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../content.dart';
import '../state.dart';
import '../theme.dart';
import '../tones.dart';
import 'dictionary.dart';

const _sections = ['culture', 'city', 'life', 'uni', 'chengyu', 'saying', 'people', 'history', 'tech', 'star', 'business'];

/// Each section has its own colour, used for its marks and buttons.
Color sectionColor(String section) {
  final (light, dark) = switch (section) {
    'culture' => (const Color(0xFFC23325), const Color(0xFFFF9A8A)),
    'city' => (const Color(0xFF2458C9), const Color(0xFF8FB6FF)),
    'chengyu' => (const Color(0xFF0C7665), const Color(0xFF63D9BF)),
    'life' => (const Color(0xFFB0450A), const Color(0xFFFFB38A)),
    'uni' => (const Color(0xFF1C4FA8), const Color(0xFF9CC0FF)),
    'saying' => (const Color(0xFF2E7440), const Color(0xFF8ED69A)),
    'people' => (const Color(0xFF7440B8), const Color(0xFFC9A3FF)),
    'history' => (const Color(0xFF9C5200), const Color(0xFFFFB86B)),
    'tech' => (const Color(0xFF096E8C), const Color(0xFF6FD0EE)),
    'star' => (const Color(0xFFB02A6D), const Color(0xFFFF9CC8)),
    _ => (const Color(0xFF8A5A00), const Color(0xFFFFC65C)),
  };
  return app.dark ? dark : light;
}

/// Everybody gets the same story on the same day.
Article storyOfTheDay(List<Article> all) {
  final now = DateTime.now();
  final day = DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  return all[day * 37 % all.length];
}

class ChinaScreen extends StatefulWidget {
  const ChinaScreen({super.key});
  @override
  State<ChinaScreen> createState() => _ChinaScreenState();
}

class _ChinaScreenState extends State<ChinaScreen> {
  String section = _sections.first;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final all = app.content.articles;
          final list = all.where((a) => a.section == section).toList();
          final read = all.where((a) => app.readStories.contains(a.id)).length;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: EdgeInsets.fromLTRB(18, MediaQuery.paddingOf(context).top + 18, 18, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(app.t('china'), style: h1),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                          value: all.isEmpty ? 0 : read / all.length, minHeight: 9, color: brand, backgroundColor: line),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('$read / ${all.length} ${app.t('story_read')}', style: soft),
                ]),
              ]),
            ),
            PillBar(children: [
              for (final s in _sections)
                Pill(app.t('s_$s'), on: s == section, onTap: () => setState(() => section = s)),
            ]),
            Expanded(
              child: ListView(
                key: ValueKey(section),
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                children: [
                  if (section == _sections.first && all.isNotEmpty) ...[
                    _today(storyOfTheDay(all)),
                    const SizedBox(height: 18),
                  ],
                  ...section == 'history' ? _timeline(list) : _wall(list),
                ],
              ),
            ),
          ]);
        },
      );

  Widget _today(Article a) => Stack(children: [
        _card(a, 330),
        Positioned(
          left: 16,
          top: 16,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(20)),
              child: Text(app.t('story_today'),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: night)),
            ),
          ),
        ),
      ]);

  /// One wide picture, then two small ones, and again.
  List<Widget> _wall(List<Article> list) {
    final rows = <Widget>[];
    for (var i = 0; i < list.length;) {
      if (i % 3 == 0 || i + 1 >= list.length) {
        rows.add(_card(list[i], 226));
        i++;
      } else {
        rows.add(Row(children: [
          Expanded(child: _card(list[i], 208, small: true)),
          const SizedBox(width: 14),
          Expanded(child: _card(list[i + 1], 208, small: true)),
        ]));
        i += 2;
      }
      rows.add(const SizedBox(height: 14));
    }
    return rows;
  }

  /// History is one road from the oldest story to today.
  List<Widget> _timeline(List<Article> list) => [
        for (var i = 0; i < list.length; i++)
          Stack(children: [
            Positioned(
                left: 10,
                top: i == 0 ? 34 : 0,
                bottom: i == list.length - 1 ? null : 0,
                height: i == list.length - 1 ? 34 : null,
                child: Container(width: 4, color: line)),
            Positioned(
              left: 0,
              top: 24,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: app.readStories.contains(list[i].id) ? sectionColor('history') : surface,
                    border: Border.all(color: sectionColor('history'), width: 4)),
              ),
            ),
            Padding(
                padding: const EdgeInsets.only(left: 38, bottom: 16),
                child: _card(list[i], 200)),
          ]),
      ];

  Widget _card(Article a, double height, {bool small = false}) => Press(
        face: surface,
        edge: line,
        radius: 26,
        depth: 5,
        onTap: () => push(context, ArticlePage(a)),
        child: Cover(a, height: height, small: small, read: app.readStories.contains(a.id)),
      );
}

/// The picture of a story. New stories from the server bring their own picture.
class StoryArt extends StatelessWidget {
  const StoryArt(this.a, {super.key, this.width = 720});
  final Article a;
  final int width; // how many pixels are worth decoding

  @override
  Widget build(BuildContext context) {
    final url = app.photo(a.id);
    Widget section() => Image.asset('assets/art/s_${a.section}.png',
        fit: BoxFit.cover, excludeFromSemantics: true, errorBuilder: (_, __, ___) => ColoredBox(color: brand));
    Widget drawn() => Image.asset('assets/stories/${a.id}.webp',
        fit: BoxFit.cover, excludeFromSemantics: true, errorBuilder: (_, __, ___) => section());
    return Image.asset('assets/photos/${a.id}.webp',
        fit: BoxFit.cover,
        cacheWidth: width,
        excludeFromSemantics: true,
        errorBuilder: (_, __, ___) => url == null
            ? drawn()
            : Image.network(url, fit: BoxFit.cover, cacheWidth: width, errorBuilder: (_, __, ___) => drawn()));
  }
}

class Cover extends StatelessWidget {
  const Cover(this.a, {super.key, required this.height, this.small = false, this.read = false});
  final Article a;
  final double height;
  final bool small;
  final bool read;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(fit: StackFit.expand, children: [
          StoryArt(a, width: small ? 480 : 720),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [.35, .72, 1],
                  colors: [Color(0x000B1130), Color(0xB00B1130), Color(0xF00B1130)]),
            ),
          ),
          if (read)
            const Positioned(
              right: 12,
              top: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Color(0xFF1B7F4F), shape: BoxShape.circle),
                child: Padding(padding: EdgeInsets.all(5), child: Icon(Icons.check_rounded, color: Colors.white, size: 18)),
              ),
            ),
          Positioned(
            left: small ? 12 : 18,
            right: small ? 12 : 18,
            bottom: small ? 11 : 14,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(a.zh, style: brush(small ? 31 : 42, color: Colors.white))),
              const SizedBox(height: 3),
              Text(app.tr(a.t),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: small ? 13.5 : 17, height: 1.22, fontWeight: FontWeight.w700, color: Colors.white)),
            ]),
          ),
        ]),
      );
}

/// White text on a dark glass, over one picture that fills the whole screen.
const _glass = Color(0xB8080D26);
const _pale = Color(0xFFC6CEF2);

class ArticlePage extends StatefulWidget {
  const ArticlePage(this.a, {super.key});
  final Article a;
  @override
  State<ArticlePage> createState() => _ArticlePageState();
}

class _ArticlePageState extends State<ArticlePage> {
  final scroll = ScrollController();
  Article get a => widget.a;
  Color get tint => sectionColor(a.section);

  static const _own18 = TextStyle(fontSize: 18, height: 1.62, fontWeight: FontWeight.w500, color: Colors.white);
  static const _note = TextStyle(fontSize: 14, height: 1.35, fontWeight: FontWeight.w500, color: _pale);
  static const _head = TextStyle(fontSize: 19, height: 1.25, fontWeight: FontWeight.w900, color: Colors.white);

  @override
  void initState() {
    super.initState();
    scroll.addListener(_seen);
    // A story that fits on the screen has nothing to scroll.
    WidgetsBinding.instance.addPostFrameCallback((_) => _seen());
  }

  void _seen() {
    if (!mounted || !scroll.hasClients) return;
    final p = scroll.position;
    if (p.pixels > p.maxScrollExtent - 260) app.markStory(a.id);
  }

  @override
  void dispose() {
    app.voice.stop();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final chinese = app.storyChinese && a.chinese.isNotEmpty;
          final size = MediaQuery.sizeOf(context);
          final top = MediaQuery.paddingOf(context).top;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: Scaffold(
              backgroundColor: const Color(0xFF080D26),
              body: Stack(children: [
                Positioned.fill(child: _picture()),
                Positioned.fill(
                  child: ListView(
                      controller: scroll,
                      padding: EdgeInsets.fromLTRB(14, size.height * .4, 14, MediaQuery.paddingOf(context).bottom + 28),
                      children: [
                        _title(),
                        if (a.chinese.isNotEmpty) ...[const SizedBox(height: 14), _switch(chinese)],
                        const SizedBox(height: 14),
                        _pane(chinese ? _chinese(context) : _own()),
                        ..._extras(context),
                        ..._more(context),
                      ],
                  ),
                ),
                Positioned(
                  left: 10,
                  top: top + 6,
                  child: IconButton(
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    style: IconButton.styleFrom(backgroundColor: _glass, minimumSize: const Size(46, 46)),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  ),
                ),
              ]),
            ),
          );
        },
      );

  /// The picture gets darker and comes a little closer while you read.
  Widget _picture() => AnimatedBuilder(
        animation: scroll,
        builder: (context, child) {
          final read = scroll.hasClients ? (scroll.offset / 380).clamp(0.0, 1.0) : 0.0;
          return Stack(fit: StackFit.expand, children: [
            Transform.scale(scale: 1 + .08 * read, child: child),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, .28, .62],
                    colors: [
                      Color.fromRGBO(8, 13, 38, .35 + .25 * read),
                      Color.fromRGBO(8, 13, 38, .05 + .5 * read),
                      Color.fromRGBO(8, 13, 38, .72),
                    ]),
              ),
            ),
          ]);
        },
        child: StoryArt(a),
      );

  Widget _pane(List<Widget> children) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
        decoration: BoxDecoration(
            color: _glass,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0x24FFFFFF), width: 1)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  Widget _title() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(color: _glass, borderRadius: BorderRadius.circular(20)),
            child: Text(app.t('s_${a.section}'),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: a.zh.length > 6
                  ? Text(a.zh, style: brush(34, color: Colors.white))
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(a.zh, style: brush(62, color: Colors.white))),
            ),
            _listen(a.zh, size: 30),
          ]),
          Text(a.py, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: gold)),
          const SizedBox(height: 6),
          Text(app.tr(a.t),
              style: const TextStyle(fontSize: 25, height: 1.2, fontWeight: FontWeight.w900, color: Colors.white)),
        ]),
      );

  Widget _listen(String text, {double size = 26, bool slow = false, bool story = false}) => IconButton(
        tooltip: app.t(slow ? 'slow' : 'listen'),
        iconSize: size,
        color: gold,
        onPressed: () => app.voice.say(text, slow: slow, story: story),
        icon: Icon(slow ? Icons.slow_motion_video_rounded : Icons.volume_up_rounded),
      );

  Widget _switch(bool chinese) {
    Widget side(String label, bool on, bool toChinese) => Expanded(
          child: Semantics(
            button: true,
            selected: on,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                app.voice.stop();
                app.setStoryView(chinese: toChinese);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: on ? gold : null, borderRadius: BorderRadius.circular(18)),
                child: Text(label,
                    style: toChinese
                        ? hanzi(20, color: on ? night : Colors.white)
                        : TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: on ? night : Colors.white)),
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: _glass,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0x24FFFFFF), width: 1)),
      child: Row(children: [
        side(app.content.languages[app.lang] ?? 'English', !chinese, false),
        side(app.t('in_chinese'), chinese, true),
      ]),
    );
  }

  /// The story in the reader's language: a strong opening, then the details.
  List<Widget> _own() {
    final parts = app.tr(a.body).split('\n\n');
    return [
      Text(parts.first,
          style: const TextStyle(fontSize: 20, height: 1.45, fontWeight: FontWeight.w700, color: Colors.white)),
      for (final p in parts.skip(1)) ...[const SizedBox(height: 18), Text(p, style: _own18)],
    ];
  }

  List<Widget> _chinese(BuildContext context) => [
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: night),
              onPressed: () => app.voice.sayAll([for (final s in a.chinese) s.map((t) => t.text).join()], story: true),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(app.t('story_play'), textAlign: TextAlign.center),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(
              tooltip: app.t('story_stop'),
              onPressed: app.voice.stop,
              style: IconButton.styleFrom(
                  minimumSize: const Size(52, 52), side: const BorderSide(color: Color(0x55FFFFFF), width: 1.5)),
              icon: const Icon(Icons.stop_rounded, color: Colors.white)),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: Text(app.t('story_tap'), style: _note)),
          const SizedBox(width: 10),
          Text(app.t('story_pinyin'), style: _note.copyWith(fontWeight: FontWeight.w700)),
          Switch(
              value: app.storyPinyin,
              activeThumbColor: night,
              activeTrackColor: gold,
              onChanged: (v) => app.setStoryView(pinyin: v)),
        ]),
        const SizedBox(height: 8),
        for (final s in a.chinese)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Wrap(
                    spacing: 5,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: [for (final t in s) _word(context, t)]),
              ),
              _listen(s.map((t) => t.text).join(), size: 24, story: true),
            ]),
          ),
      ];

  Widget _word(BuildContext context, Token t) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: t.py.isEmpty ? null : () => _explain(context, t),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (app.storyPinyin)
            Text.rich(TextSpan(children: [
              for (final p in t.py)
                TextSpan(
                    text: p,
                    style: TextStyle(
                        fontSize: 13, height: 1.3, fontWeight: FontWeight.w500, color: darkTones[toneOf(p)])),
              if (t.py.isEmpty) const TextSpan(text: ' ', style: TextStyle(fontSize: 13, height: 1.3)),
            ])),
          Text(t.text, style: hanzi(25, color: Colors.white)),
        ]),
      );

  static const _guideIcons = {
    'see': Icons.photo_camera_rounded,
    'eat': Icons.ramen_dining_rounded,
    'go': Icons.train_rounded,
    'study': Icons.school_rounded,
    'strong': Icons.workspace_premium_rounded,
    'apply': Icons.fact_check_rounded,
  };

  /// Cities get a small guide, chengyu an example from today's life.
  List<Widget> _extras(BuildContext context) => [
        if (a.example != null) ...[
          const SizedBox(height: 12),
          _pane([Text(app.t('story_use'), style: _head), const SizedBox(height: 10), _phrase(a.example!)]),
        ],
        if (a.guide != null) ...[
          for (final g in a.guide!.parts.entries) ...[
            const SizedBox(height: 12),
            _pane([
              Row(children: [
                Icon(_guideIcons[g.key], color: gold, size: 26),
                const SizedBox(width: 10),
                Expanded(child: Text(app.t(g.key == 'strong' && a.id != 'xuezhongguo' ? 'guide_subjects' : 'guide_${g.key}'), style: _head)),
              ]),
              const SizedBox(height: 8),
              Text(app.tr(g.value), style: _own18.copyWith(fontSize: 17, height: 1.5)),
            ]),
          ],
          if (a.guide!.phrases.isNotEmpty) ...[
            const SizedBox(height: 12),
            _pane([
              Text(app.t('guide_say'), style: _head),
              for (final s in a.guide!.phrases) ...[const SizedBox(height: 12), _phrase(s)],
            ]),
          ],
        ],
      ];

  Widget _phrase(Sentence s) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.text, style: hanzi(23, color: Colors.white)),
            Text(s.py, style: const TextStyle(fontSize: 14, height: 1.35, fontWeight: FontWeight.w500, color: gold)),
            const SizedBox(height: 3),
            Text(app.tr(s.t), style: _own18.copyWith(fontSize: 16, height: 1.4)),
          ]),
        ),
        _listen(s.text),
      ]);

  void _explain(BuildContext context, Token t) {
    final word = app.content.words[t.zh];
    app.voice.say(t.zh);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: ground,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.zh, style: hanzi(42)),
                  Text(t.py.join(' '), style: h2.copyWith(color: tint)),
                ]),
              ),
              SpeakButton(t.zh, size: 32),
              SpeakButton(t.zh, slow: true, size: 28),
            ]),
            const SizedBox(height: 12),
            Text(word == null ? app.t('story_word') : app.tr(word.t),
                style: word == null ? soft : body.copyWith(fontSize: 19, fontWeight: FontWeight.w700)),
            if (word != null) ...[
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(sheet).pop();
                    push(context, WordPage(word));
                  },
                  icon: const Icon(Icons.menu_book_rounded),
                  label: Text(app.t('dictionary')),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }

  List<Widget> _more(BuildContext context) {
    final same = app.content.articles.where((x) => x.section == a.section).toList();
    final at = same.indexWhere((x) => x.id == a.id);
    final next = same.length < 2 ? null : same[(at + 1) % same.length];
    return [
      if (a.fact != null) ...[
        const SizedBox(height: 12),
        _pane([
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.lightbulb_rounded, color: gold, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(app.t('story_fact'), style: _head),
                const SizedBox(height: 4),
                Text(app.tr(a.fact!), style: _own18.copyWith(fontSize: 17, height: 1.5)),
              ]),
            ),
          ]),
        ]),
      ],
      if (next != null) ...[
        const SizedBox(height: 24),
        Padding(
            padding: const EdgeInsets.only(left: 6), child: Text(app.t('story_next'), style: _head)),
        const SizedBox(height: 10),
        Press(
          face: const Color(0xFF18214F),
          edge: const Color(0x55FFFFFF),
          radius: 26,
          depth: 3,
          onTap: () => Navigator.of(context)
              .pushReplacement(MaterialPageRoute<void>(builder: (_) => ArticlePage(next))),
          child: Cover(next, height: 176, read: app.readStories.contains(next.id)),
        ),
      ],
    ];
  }
}
