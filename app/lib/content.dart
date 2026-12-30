import 'dart:convert';
import 'dart:ui' show Offset;

import 'package:flutter/services.dart';

typedef Tr = Map<String, String>;

Tr _tr(dynamic j) => (j as Map).map((k, v) => MapEntry('$k', '$v'));
List<String> _strings(dynamic j) => (j as List).map((e) => '$e').toList();

class Word {
  Word(this.id, this.py, this.unit, this.level, this.t);
  factory Word.fromJson(Map j) =>
      Word(j['id'], _strings(j['py']), j['u'], j['l'], _tr(j['t']));
  final String id; // the characters themselves, e.g. 你好
  final List<String> py; // one entry per syllable
  final String unit;
  final int level;
  final Tr t;
  String get pinyin => py.join(' ');
}

class Sentence {
  Sentence(this.zh, this.py, this.t, this.level);
  factory Sentence.fromJson(Map j, int level) =>
      Sentence(_strings(j['zh']), j['py'], _tr(j['t']), level);
  final List<String> zh; // word by word
  final String py;
  final Tr t;
  final int level;
  String get text => zh.join();
}

class Unit {
  Unit(this.id, this.level, this.zh, this.t, this.words, this.sentences);
  final String id;
  final int level;
  final String zh;
  final Tr t;
  final List<Word> words;
  final List<Sentence> sentences;

  static const perLesson = 5;
  int get lessons => (words.length / perLesson).ceil();
  List<Word> lessonWords(int i) =>
      words.skip(i * perLesson).take(perLesson).toList();
}

class Grammar {
  Grammar(this.id, this.level, this.pattern, this.t, this.body, this.examples, this.mistake);
  final String id;
  final int level;
  final String pattern;
  final Tr t;
  final Tr body;
  final List<Sentence> examples;
  final List<String> mistake; // [wrong, right] or empty
}

/// One word of a Chinese story, with the signs that stand around it.
class Token {
  Token(this.zh, this.py, this.after, this.before);
  final String zh;
  final List<String> py;
  final String after;
  final String before;
  String get text => '$before$zh$after';
}

/// The practical part of a city page.
class Guide {
  Guide(this.parts, this.phrases);
  factory Guide.fromJson(Map g) => Guide(
        {for (final k in const ['see', 'eat', 'go', 'study', 'strong', 'apply']) if (g[k] != null) k: _tr(g[k])},
        [for (final s in g['s'] as List) Sentence.fromJson(s as Map, 1)],
      );
  final Map<String, Tr> parts;
  final List<Sentence> phrases;
}

class Article {
  Article(this.id, this.section, this.zh, this.py, this.t, this.body,
      [this.fact, this.chinese = const [], this.example, this.guide]);
  factory Article.fromJson(Map a) => Article(
        a['id'], a['sec'], a['zh'], a['py'], _tr(a['t']), _tr(a['b']),
        a['f'] == null ? null : _tr(a['f']),
        [
          for (final s in (a['z'] ?? const []) as List)
            [
              for (final t in s as List)
                Token(t[0], '${t[1]}'.isEmpty ? const [] : '${t[1]}'.split(' '), t[2], t[3])
            ]
        ],
        a['x'] == null ? null : Sentence.fromJson(a['x'] as Map, 3),
        a['g'] == null ? null : Guide.fromJson(a['g'] as Map),
      );
  final String id;
  final String section;
  final String zh;
  final String py;
  final Tr t;
  final Tr body; // paragraphs are separated by an empty line
  final Tr? fact;
  final List<List<Token>> chinese; // sentences of the easy Chinese version
  final Sentence? example; // how the expression is used today
  final Guide? guide; // cities only
}

class Glyph {
  Glyph(this.strokes, this.medians);
  final List<String> strokes; // SVG outlines
  final List<List<Offset>> medians; // the centre line of each stroke
}

/// Everything the app teaches. Bundled with the app, so it works offline, and
/// replaced by a newer pack from Supabase when there is one.
class Content {
  final List<Unit> units = [];
  final Map<String, Word> words = {};
  final List<Grammar> grammar = [];
  final List<Article> articles = [];
  final Map<String, String> languages = {}; // code -> name
  final Map<String, Tr> ui = {};
  Map<String, dynamic> _strokes = {};
  final Map<String, Glyph?> _glyphs = {};

  /// Version of the content inside this app. Packs on the server need a higher
  /// number to be loaded: python tools/build_content.py 26
  static const bundle = 26;
  static const packs = ['words', 'grammar', 'china', 'ui'];

  static Future<String> bundled(String name) =>
      rootBundle.loadString('assets/content/$name.json');

  bool _moreStrokes = false;

  /// The strokes of these characters. Those that only HSK 7–9 uses are in a
  /// second file, which most learners never need.
  Future<void> loadStrokes(Iterable<String> chars) async {
    if (_strokes.isEmpty) _strokes = jsonDecode(await bundled('strokes'));
    if (_moreStrokes || chars.every(_strokes.containsKey)) return;
    _strokes.addAll(jsonDecode(await bundled('strokes7')) as Map<String, dynamic>);
    _moreStrokes = true;
    _glyphs.removeWhere((_, g) => g == null);
  }

  Glyph? glyph(String ch) => _glyphs.putIfAbsent(ch, () {
        final j = _strokes[ch];
        if (j == null) return null;
        return Glyph(
          _strings(j['s']),
          (j['m'] as List)
              .map((m) => (m as List)
                  .map((p) => Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()))
                  .toList())
              .toList(),
        );
      });

  void apply(String pack, String source) {
    final dynamic j = jsonDecode(source);
    switch (pack) {
      case 'words':
        final newWords = <String, Word>{};
        for (final w in j['words'] as List) {
          final word = Word.fromJson(w as Map);
          newWords[word.id] = word;
        }
        final byUnit = <String, List<Word>>{};
        for (final w in newWords.values) {
          (byUnit[w.unit] ??= []).add(w);
        }
        final newUnits = <Unit>[];
        for (final u in j['units'] as List) {
          final int level = u['l'];
          newUnits.add(Unit(
            u['id'],
            level,
            u['zh'],
            _tr(u['t']),
            byUnit[u['id']] ?? [],
            (u['s'] as List).map((s) => Sentence.fromJson(s as Map, level)).toList(),
          ));
        }
        words
          ..clear()
          ..addAll(newWords);
        units
          ..clear()
          ..addAll(newUnits);
      case 'grammar':
        final list = (j as List).map((g) {
          final int level = g['l'];
          return Grammar(
            g['id'],
            level,
            g['p'],
            _tr(g['t']),
            _tr(g['b']),
            (g['s'] as List).map((s) => Sentence.fromJson(s as Map, level)).toList(),
            g['x'] == null ? const [] : _strings(g['x']),
          );
        }).toList();
        grammar
          ..clear()
          ..addAll(list);
      case 'china':
        final list = (j as List).map((a) => Article.fromJson(a as Map)).toList();
        articles
          ..clear()
          ..addAll(list);
      case 'ui':
        final langs = _tr(j['languages']);
        final strings =
            (j['strings'] as Map).map((k, v) => MapEntry('$k', _tr(v)));
        languages
          ..clear()
          ..addAll(langs);
        ui
          ..clear()
          ..addAll(strings);
    }
  }

  List<int> get levels => units.map((u) => u.level).toSet().toList()..sort();
  List<Word> wordsUpTo(int level) =>
      words.values.where((w) => w.level <= level).toList();
  List<Sentence> sentencesUpTo(int level) => [
        for (final u in units)
          if (u.level <= level) ...u.sentences
      ];
}

/// The new HSK 3.0 has one word list for its three highest levels.
String hskName(int level) => level >= 7 ? 'HSK 7–9' : 'HSK $level';
