import 'dart:convert';

import 'package:flutter/services.dart';

/// A text of an exam. HSK 1 and 2 also show pinyin: [word, pinyin, sign after, sign before].
class MockText {
  MockText(this.text, this.words, [this.english]);
  final String text;
  final List<List<String>>? words;
  final String? english; // only in the CSCA papers that come in two languages
  bool get isPicture => text.startsWith('@');
  String get picture => text.substring(1);

  static MockText? of(dynamic j) => j == null
      ? null
      : MockText(j['x'],
          j['y'] == null ? null : [for (final t in j['y'] as List) [for (final s in t as List) '$s']],
          j['e']);
}

/// One speaker: A is a woman, B a man, Q reads the question.
class MockLine {
  MockLine(this.who, this.parts);
  final String who;
  final List<String> parts;
  String get text => parts.join();

  static List<MockLine> list(dynamic j) => [
        for (final a in j as List? ?? const []) MockLine(a[0], [for (final s in a[1] as List) '$s'])
      ];
}

/// Something several questions share: a text to read or something to hear.
class MockGroup {
  MockGroup(this.text, this.audio);
  final MockText? text;
  final List<MockLine> audio;
}

class MockQ {
  MockQ(Map j, this.number)
      : rule = j['r'],
        audio = MockLine.list(j['a']),
        bank = j['b'],
        group = j['g'],
        prompt = MockText.of(j['p']),
        prompt2 = MockText.of(j['p2']),
        options = [for (final o in j['o'] as List? ?? const []) MockText.of(o)!],
        answer = j['c'],
        write = j['w'],
        model = j['m'],
        solution = MockText.of(j['h']),
        length = j['n'] ?? 0,
        pictures = [for (final i in j['i'] as List? ?? const []) '$i'];

  final int number;
  final String rule;
  final List<MockLine> audio;
  final int? bank;
  final int? group;
  final MockText? prompt;
  final MockText? prompt2;
  final List<MockText> options;
  final int? answer; // the right one of the options or of the bank
  final String? write; // the character to write
  final String? model; // an example for a free text
  final MockText? solution; // a short way to the answer
  final int length; // the shortest free text, in characters
  final List<String> pictures;

  bool get free => model != null;
}

class MockSection {
  MockSection(this.kind, this.minutes, this.questions);
  final String kind; // listen, read, write
  final int minutes;
  final List<MockQ> questions;

  /// What is on one page: the questions about the same text or recording together.
  late final List<List<MockQ>> pages = () {
    final out = <List<MockQ>>[];
    for (final q in questions) {
      final last = out.isEmpty ? null : out.last.last;
      final together = last != null &&
          last.rule == q.rule &&
          (q.group != null ? q.group == last.group : q.rule == 'read_order' && q.bank == last.bank);
      together ? out.last.add(q) : out.add([q]);
    }
    return out;
  }();
}

class Mock {
  Mock(Map j)
      : level = j['l'],
        paper = j['n'] ?? 1,
        banks = [for (final b in j['b'] as List) [for (final o in b as List) MockText.of(o)!]],
        groups = [for (final g in j['g'] as List) MockGroup(MockText.of(g['t']), MockLine.list(g['a']))] {
    var n = 0;
    for (final s in j['s'] as List) {
      sections.add(MockSection(s['k'], s['m'], [for (final q in s['q'] as List) MockQ(q as Map, ++n)]));
    }
  }

  final int level;
  final int paper; // test 1, test 2 …
  final List<List<MockText>> banks;
  final List<MockGroup> groups;
  final List<MockSection> sections = [];

  /// 101 to 105 are the five papers of the CSCA, 1 to 6 the levels of the HSK.
  bool get csca => level > 100;
  bool get twoLanguages => csca && level <= 103;

  /// Easy levels hear everything twice.
  int get times => level <= 3 ? 2 : 1;
  int get minutes => sections.fold(0, (n, s) => n + s.minutes);
  int get count => sections.fold(0, (n, s) => n + s.questions.length);

  List<MockText> choices(MockQ q) => q.bank == null ? q.options : banks[q.bank!];

  static List<Mock>? _all;
  static Future<List<Mock>> load() async => _all ??= [
        for (final file in ['exams', 'csca'])
          for (final e in jsonDecode(await rootBundle.loadString('assets/content/$file.json')) as List) Mock(e as Map)
      ];
}

/// The answers of one try.
class MockAnswers {
  final Map<int, int> picks = {};
  final Map<int, String> texts = {};

  bool given(MockQ q) => picks.containsKey(q.number) || (texts[q.number]?.trim().isNotEmpty ?? false);

  /// Null for a free text, which nobody can mark by machine.
  bool? ok(MockQ q) => q.free
      ? null
      : q.write != null
          ? texts[q.number]?.trim() == q.write
          : picks[q.number] == q.answer;

  int right(MockSection s) => s.questions.where((q) => ok(q) == true).length;
  int marked(MockSection s) => s.questions.where((q) => !q.free).length;

  /// 0 to 100, or null when the part has only free texts.
  int? score(MockSection s) => marked(s) == 0 ? null : (100 * right(s) / marked(s)).round();
}
