import 'package:flutter/material.dart';

import '../content.dart';
import '../state.dart';
import '../theme.dart';
import '../tones.dart';
import 'dictionary.dart';

const _sections = ['culture', 'city', 'chengyu', 'saying', 'people', 'history', 'tech', 'star', 'business'];

/// Each section has its own colour, used for its marks and buttons.
Color sectionColor(String section) {
  final (light, dark) = switch (section) {
    'culture' => (const Color(0xFFC23325), const Color(0xFFFF9A8A)),
    'city' => (const Color(0xFF2458C9), const Color(0xFF8FB6FF)),
    'chengyu' => (const Color(0xFF0C7665), const Color(0xFF63D9BF)),
    'saying' => (const Color(0xFF2E7440), const Color(0xFF8ED69A)),
    'people' => (const Color(0xFF7440B8), const Color(0xFFC9A3FF)),
    'history' => (const Color(0xFF9C5200), const Color(0xFFFFB86B)),
    'tech' => (const Color(0xFF096E8C), const Color(0xFF6FD0EE)),
    'star' => (const Color(0xFFB02A6D), const Color(0xFFFF9CC8)),
    _ => (const Color(0xFF8A5A00), const Color(0xFFFFC65C)),
  };
  return app.dark ? dark : light;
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
                children: section == 'history' ? _timeline(list) : _wall(list),
              ),
            ),
          ]);
        },
      );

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

/// The drawn picture of a story, or your own photo when one is uploaded.
class StoryArt extends StatelessWidget {
  const StoryArt(this.a, {super.key});
  final Article a;

  @override
  Widget build(BuildContext context) {
    final url = app.photo(a.id);
    return Stack(fit: StackFit.expand, children: [
      Image.asset('assets/stories/${a.id}.webp',
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (_, __, ___) => Image.asset('assets/art/s_${a.section}.png',
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, __, ___) => ColoredBox(color: brand))),
      if (url != null)
        Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
    ]);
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
          StoryArt(a),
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
          return Scaffold(
            body: CustomScrollView(controller: scroll, slivers: [
              SliverAppBar(
                expandedHeight: 340,
                pinned: true,
                stretch: true,
                backgroundColor: night,
                foregroundColor: Colors.white,
                leading: Padding(
                  padding: const EdgeInsets.all(6),
                  child: IconButton(
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    style: IconButton.styleFrom(backgroundColor: const Color(0x990B1130)),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  stretchModes: const [StretchMode.zoomBackground],
                  background: StoryArt(a),
                ),
                // The rounded top of the page lies over the picture.
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(26),
                  child: Container(
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: ground, borderRadius: const BorderRadius.vertical(top: Radius.circular(30))),
                    child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(color: line, borderRadius: BorderRadius.circular(3))),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Text(app.t('s_${a.section}'), style: soft.copyWith(color: tint, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(app.tr(a.t), style: h1),
                    const SizedBox(height: 14),
                    _title(),
                    if (a.chinese.isNotEmpty) ...[const SizedBox(height: 16), _switch(chinese)],
                    const SizedBox(height: 20),
                    if (chinese) ..._chinese(context) else ..._own(),
                    ..._more(context),
                  ]),
                ),
              ),
            ]),
          );
        },
      );

  Widget _title() => Panel(
        onTap: () => app.voice.say(a.zh),
        child: Row(children: [
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.zh, style: hanzi(26)),
            const SizedBox(height: 2),
            Text(a.py, style: soft.copyWith(color: tint)),
          ])),
          SpeakButton(a.zh, size: 30),
          SpeakButton(a.zh, slow: true),
        ]),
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
                decoration: BoxDecoration(color: on ? brand : null, borderRadius: BorderRadius.circular(16)),
                child: Text(label,
                    style: toChinese
                        ? hanzi(20, color: on ? onBrand : ink)
                        : TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: on ? onBrand : ink)),
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: line, width: 1.5)),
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
      Container(
        padding: const EdgeInsets.only(left: 16),
        decoration: BoxDecoration(border: Border(left: BorderSide(color: tint, width: 5))),
        child: Text(parts.first, style: body.copyWith(fontSize: 19, height: 1.5, fontWeight: FontWeight.w700)),
      ),
      for (final p in parts.skip(1)) ...[
        const SizedBox(height: 20),
        Text(p, style: body.copyWith(fontSize: 18, height: 1.62)),
      ],
    ];
  }

  List<Widget> _chinese(BuildContext context) => [
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () => app.voice.say(a.chineseText),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(app.t('story_play'), textAlign: TextAlign.center),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(
              tooltip: app.t('story_stop'),
              onPressed: app.voice.stop,
              style: IconButton.styleFrom(minimumSize: const Size(52, 52), side: BorderSide(color: line, width: 1.5)),
              icon: Icon(Icons.stop_rounded, color: ink)),
        ]),
        Row(children: [
          Expanded(child: Text(app.t('story_tap'), style: soft)),
          const SizedBox(width: 10),
          Text(app.t('story_pinyin'), style: soft.copyWith(fontWeight: FontWeight.w700)),
          Switch(value: app.storyPinyin, onChanged: (v) => app.setStoryView(pinyin: v)),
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
              SpeakButton(s.map((t) => t.text).join(), size: 24),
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
                        fontSize: 13, height: 1.3, fontWeight: FontWeight.w500, color: toneColors[toneOf(p)])),
              if (t.py.isEmpty) const TextSpan(text: ' ', style: TextStyle(fontSize: 13, height: 1.3)),
            ])),
          Text(t.text, style: hanzi(25)),
        ]),
      );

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
        const SizedBox(height: 24),
        Panel(
          color: noticePale,
          border: line,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.lightbulb_rounded, color: tint, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(app.t('story_fact'), style: h2),
                const SizedBox(height: 4),
                Text(app.tr(a.fact!), style: body.copyWith(fontSize: 17)),
              ]),
            ),
          ]),
        ),
      ],
      if (next != null) ...[
        const SizedBox(height: 28),
        Text(app.t('story_next'), style: h2),
        const SizedBox(height: 10),
        Press(
          face: surface,
          edge: line,
          radius: 26,
          depth: 5,
          onTap: () => Navigator.of(context)
              .pushReplacement(MaterialPageRoute<void>(builder: (_) => ArticlePage(next))),
          child: Cover(next, height: 176, read: app.readStories.contains(next.id)),
        ),
      ],
    ];
  }
}
