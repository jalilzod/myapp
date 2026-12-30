import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hanora/content.dart';
import 'package:hanora/exercises.dart';
import 'package:hanora/screens/account.dart';
import 'package:hanora/screens/author.dart';
import 'package:hanora/screens/china.dart';
import 'package:hanora/screens/dictionary.dart';
import 'package:hanora/screens/exam.dart';
import 'package:hanora/screens/games.dart';
import 'package:hanora/screens/grammar.dart';
import 'package:hanora/screens/journey.dart';
import 'package:hanora/screens/learn.dart';
import 'package:hanora/screens/me.dart';
import 'package:hanora/names.dart';
import 'package:hanora/pitch.dart';
import 'package:hanora/screens/my_name.dart';
import 'package:hanora/screens/onboarding.dart';
import 'package:hanora/screens/partners.dart';
import 'package:hanora/screens/ranks.dart';
import 'package:hanora/screens/runner.dart';
import 'package:hanora/screens/tone_check.dart';
import 'package:hanora/state.dart';
import 'package:hanora/theme.dart';
import 'package:hanora/tones.dart';
import 'package:hanora/voice.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('tone marks go on the right vowel', () {
    expect(withTone('hao', 3), 'hǎo');
    expect(withTone('xue', 2), 'xué');
    expect(withTone('dou', 1), 'dōu');
    expect(withTone('liu', 4), 'liù');
    expect(withTone('gui', 4), 'guì');
    expect(withTone('nǚ', 4), 'nǜ');
    expect(toneOf('péng'), 2);
    expect(toneOf('you'), 0);
  });

  test('every text of the app has a recorded voice', () async {
    expect(Voice.keyOf('你好，朋友！'), '你好朋友');
    expect(Voice.packOf('你好'), 35);
    final c = Content();
    for (final p in Content.packs) {
      c.apply(p, await Content.bundled(p));
    }
    // Only the list at the start of every file, once: all sounds together are too big for the memory.
    final recorded = <String>{};
    for (final MapEntry(key: set, value: packs) in Voice.sets.entries) {
      for (var n = 0; n < packs; n++) {
        final file = File('assets/voice/$set${n.toString().padLeft(2, '0')}.bin').openSync();
        final head = ByteData.sublistView(file.readSync(4)).getUint32(0, Endian.little);
        for (final key in (jsonDecode(utf8.decode(file.readSync(head))) as Map).keys) {
          expect(Voice.packOf('$key', packs), n);
          recorded.add('$key');
        }
        file.closeSync();
      }
    }
    final missing = <String>[];
    Future<void> need(String text, {bool story = false}) async {
      if (!recorded.contains(Voice.keyOf(text, story: story))) missing.add(text);
    }

    for (final w in c.words.values) {
      await need(w.id);
    }
    for (final u in c.units) {
      for (final s in u.sentences) {
        await need(s.text);
      }
    }
    for (final a in c.articles) {
      await need(a.zh);
      for (final s in a.chinese) {
        await need(s.map((t) => t.text).join(), story: true);
        for (final t in s.where((t) => t.py.isNotEmpty)) {
          await need(t.zh);
        }
      }
      for (final s in [if (a.example != null) a.example!, ...?a.guide?.phrases]) {
        await need(s.text);
      }
    }
    expect(missing, isEmpty);
  });

  test('challenges: more right answers win, then speed', () {
    expect(duel(9, 50000, 8, 10000), 1);
    expect(duel(8, 10000, 9, 50000), -1);
    expect(duel(8, 10000, 8, 20000), 1);
    expect(duel(8, 20000, 8, 10000), -1);
    expect(duel(8, 10000, 8, 10000), 0);
  });

  test('Tone Check hears the four tones', () {
    // A voice made of overtones that follows the textbook line of each tone.
    Uint8List voice(int tone, double hz) {
      const lines = {
        1: [.8, .8, .8, .8], 2: [.4, .45, .7, 1.0], 3: [.35, .08, .02, .4], 4: [1.0, .8, .35, 0.0],
      };
      final n = (sampleRate * .32).round();
      final out = ByteData((n + 3200) * 2);
      var phase = 0.0;
      for (var i = 0; i < n; i++) {
        final x = i / n * 3, k = x.floor().clamp(0, 2);
        final v = lines[tone]![k] + (lines[tone]![k + 1] - lines[tone]![k]) * (x - k);
        phase += 2 * pi * hz * pow(2, v * 10 / 12) / sampleRate;
        var s = 0.0;
        for (var h = 1; h < 12; h++) {
          s += sin(phase * h) / h;
        }
        final edge = min(1.0, min(i, n - i) / 900);
        out.setInt16((i + 1600) * 2, (s * edge * 6000).round(), Endian.little);
      }
      return out.buffer.asUint8List();
    }

    for (final hz in [95.0, 190.0]) {
      for (var tone = 1; tone <= 4; tone++) {
        final r = judge((voice(tone, hz), [tone]));
        expect(r.syllables.single.heard, tone);
        expect(r.score, greaterThan(75), reason: 'tone $tone at $hz Hz');
        final wrong = tone == 4 ? 1 : 4;
        expect(judge((voice(tone, hz), [wrong])).score, lessThan(60));
      }
    }
    expect(judge((Uint8List(32000), [1])).heardNothing, isTrue);
    expect(spokenTones([3, 3]), [2, 3]);
  });

  test('every name gets three Chinese names', () {
    for (final n in ['Alisher', 'Мария', 'Ҷамшед', 'Zuhro', 'Emma', 'Ülkü', 'X']) {
      for (final woman in [true, false]) {
        final list = chineseNames(n, woman: woman);
        expect(list.length, 3, reason: n);
        expect(list.map((c) => c.zh).toSet().length, 3);
        for (final c in list) {
          expect(c.py.length, c.zh.length);
        }
      }
    }
    expect(chineseNames('  ', woman: true), isEmpty);
  });

  test('all content loads and every lesson can be built in every language', () async {
    for (final p in Content.packs) {
      app.content.apply(p, await Content.bundled(p));
    }
    expect(app.content.words.length, greaterThan(10800));
    expect(app.content.levels, [1, 2, 3, 4, 5, 6, 7]);
    for (final lang in app.content.languages.keys) {
      app.lang = lang;
      for (final u in app.content.units) {
        for (var i = 0; i < u.lessons; i++) {
          for (final ex in ExMaker(u.level).lesson(u, i)) {
            if (ex.options.isNotEmpty) {
              expect(ex.options.toSet().length, 4, reason: '${ex.word?.id} $lang');
            }
          }
        }
      }
      for (final level in app.content.levels) {
        expect(ExMaker(level).exam().length, 30);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  group('every screen fits a small phone', () {
    setUpAll(() async {
      SharedPreferences.setMockInitialValues({});
      await app.init();
      for (final (family, files) in [
        ('Onest', ['Onest-500', 'Onest-700', 'Onest-900']),
        ('WenKai', ['WenKai']),
        ('MaShan', ['MaShan']),
      ]) {
        final loader = FontLoader(family);
        for (final f in files) {
          loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
        }
        await loader.load();
      }
    });

    final unit = () => app.content.units.first;
    final screens = <String, Widget Function()>{
      'learn': () => const Scaffold(body: LearnScreen()),
      for (final level in [1, 3, 5, 7]) 'map $level': () => Scaffold(body: Builder(builder: (context) => SingleChildScrollView(
          child: Column(children: journey(context, level, app.content.units.where((u) => u.level == level).toList(), unit()))))),
      'games': () => const Scaffold(body: GamesScreen()),
      'china': () => const Scaffold(body: ChinaScreen()),
      'ranks': () => const Scaffold(body: RanksScreen()),
      'me': () => const Scaffold(body: MeScreen()),
      'onboarding': () => const Onboarding(),
      'account': () => const AccountScreen(),
      'partners': () => const PartnersScreen(),
      'duel': () => Runner(title: '', kind: 'game', ref: 'duel', make: () => ExMaker(1).review(unit().words.take(10).toList()), onDuel: (_, __) async => ''),
      'dictionary': () => const DictionaryScreen(),
      'word': () => WordPage(unit().words.first),
      'unit': () => UnitScreen(unit()),
      'unit 7': () => UnitScreen(app.content.units.last),
      'word 7': () => WordPage(app.content.units.last.words.first),
      'grammar': () => const GrammarList(),
      'grammar page': () => GrammarPage(app.content.grammar.first),
      for (final s in ['chunjie', 'gaigekaifang', 'xueersi', 'zhangqian']) 'story $s': () => ArticlePage(app.content.articles.firstWhere((a) => a.id == s)),
      'story in Chinese': () {
        app.storyChinese = true;
        return ArticlePage(app.content.articles.firstWhere((a) => a.id == 'chunjie'));
      },
      'story back': () {
        app.storyChinese = false;
        return ArticlePage(app.content.articles.first);
      },
      for (final s in ['yiwu', 'wanbiguizhao', 'tianjin', 'xuezhongguo', 'beida', 'life_shichang']) 'new story $s': () => ArticlePage(app.content.articles.firstWhere((a) => a.id == s)),
      'tone check': () => const ToneCheck(),
      'my name': () => const MyName(),
      'author': () => const AuthorScreen(),
      'name card': () => Scaffold(body: NameCard(chineseNames('Мария', woman: true).first, own: 'Мария')),
      'exam': () => const ExamStart(),
      'lesson': () => Runner(title: '', kind: 'unit', ref: 'greet:0', make: () => ExMaker(1).lesson(unit(), 0)),
      'grammar quiz': () => Runner(title: '', kind: 'grammar', ref: 'grammar:ba', make: () => ExMaker(3).grammarQuiz(app.content.grammar.last)),
      'idioms': () => Runner(title: '', kind: 'game', ref: 'chengyu', make: () => ExMaker(1).idioms()),
      'result': () => const ResultScreen(correct: 9, total: 10),
    };
    for (final s in screens.entries) {
      for (final look in ['light', 'dark']) {
        for (final lang in ['en', 'ru', 'tg']) {
          testWidgets('${s.key} $look $lang', (tester) async {
            tester.view.physicalSize = const Size(720, 1280);
            tester.view.devicePixelRatio = 2;
            addTearDown(tester.view.reset);
            app.look = look;
            app.lang = lang;
            await tester.pumpWidget(MaterialApp(theme: hanoraTheme(), home: s.value()));
            await tester.pump(const Duration(seconds: 1));
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox());
            await tester.pump(const Duration(seconds: 5));
          });
        }
      }
    }
  });
}
