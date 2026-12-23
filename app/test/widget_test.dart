import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hanora/content.dart';
import 'package:hanora/exercises.dart';
import 'package:hanora/screens/account.dart';
import 'package:hanora/screens/china.dart';
import 'package:hanora/screens/dictionary.dart';
import 'package:hanora/screens/exam.dart';
import 'package:hanora/screens/games.dart';
import 'package:hanora/screens/grammar.dart';
import 'package:hanora/screens/learn.dart';
import 'package:hanora/screens/me.dart';
import 'package:hanora/screens/onboarding.dart';
import 'package:hanora/screens/partners.dart';
import 'package:hanora/screens/ranks.dart';
import 'package:hanora/screens/runner.dart';
import 'package:hanora/state.dart';
import 'package:hanora/theme.dart';
import 'package:hanora/tones.dart';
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

  test('challenges: more right answers win, then speed', () {
    expect(duel(9, 50000, 8, 10000), 1);
    expect(duel(8, 10000, 9, 50000), -1);
    expect(duel(8, 10000, 8, 20000), 1);
    expect(duel(8, 20000, 8, 10000), -1);
    expect(duel(8, 10000, 8, 10000), 0);
  });

  test('all content loads and every lesson can be built in every language', () async {
    for (final p in Content.packs) {
      app.content.apply(p, await Content.bundled(p));
    }
    expect(app.content.words.length, greaterThan(400));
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
  });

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
