import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hanora/mock.dart';
import 'package:hanora/screens/mock_exam.dart';
import 'package:hanora/state.dart';
import 'package:hanora/theme.dart';
import 'package:hanora/voice.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Draws every page of every mock exam and checks that all of it can be heard.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every exam is complete', () async {
    final voice = Voice();
    for (final mock in await Mock.load()) {
      for (final s in mock.sections) {
        expect(s.pages.expand((p) => p), s.questions);
        for (final q in s.questions) {
          final n = mock.choices(q).length;
          expect(q.free || q.write != null || (n >= 2 && q.answer! < n), isTrue, reason: 'HSK ${mock.level} ${q.number}');
          for (final o in [...mock.choices(q).where((o) => o.isPicture).map((o) => o.picture), ...q.pictures]) {
            await rootBundle.load('assets/exam/$o.webp');
          }
          if (s.kind == 'listen') expect(mockLines(mock, [q]), isNotEmpty);
          for (final (text, man, _) in mockLines(mock, [q])) {
            expect(await voice.clip(Voice.keyOf(text, story: man)) ?? await voice.clip(Voice.keyOf(text, story: !man)), isNotNull,
                reason: text);
          }
        }
      }
    }
  });

  test('the CSCA papers have the questions and the time of the real ones', () async {
    final papers = (await Mock.load()).where((m) => m.csca).toList();
    expect([for (final m in papers) (m.level, m.count, m.minutes)],
        [(101, 48, 60), (102, 48, 60), (103, 48, 60), (104, 80, 90), (105, 80, 90)]);
    for (final m in papers) {
      for (final q in m.sections.single.questions) {
        final o = m.choices(q);
        expect(o.length, q.bank == null ? 4 : 5);
        expect(o.map((x) => x.text).toSet().length, o.length, reason: '${m.level} ${q.number}');
        expect(o.map((x) => x.english ?? x.text).toSet().length, o.length, reason: '${m.level} ${q.number}');
        expect(q.solution != null, m.twoLanguages);
        for (final t in [if (q.prompt != null) q.prompt!, ...o]) {
          expect(t.english != null, m.twoLanguages);
        }
      }
    }
  });

  testWidgets('every page of every exam fits on a small phone', (tester) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final mocks = (await tester.runAsync(Mock.load))!;
    for (final lang in ['en', 'ru', 'tg']) {
      app.lang = lang;
      for (final mock in mocks) {
        final answers = MockAnswers();
        for (final page in mock.sections.expand((s) => s.pages)) {
          for (final reveal in [false, true]) {
            await tester.pumpWidget(MaterialApp(
                theme: hanoraTheme(),
                home: Scaffold(
                    body: ListView(padding: const EdgeInsets.all(20), children: [
                  MockPage(mock: mock, questions: page, answers: answers, reveal: reveal),
                ]))));
            expect(tester.takeException(), isNull, reason: 'HSK ${mock.level} ${page.first.number}');
          }
          answers.picks[page.first.number] = 0;
        }
        if (mock.csca) {
          for (final english in [true, false]) {
            mockEnglish.value = english;
            await tester.pumpWidget(MaterialApp(
                theme: hanoraTheme(),
                home: MockReview(
                    key: ValueKey(english), mock: mock, answers: answers, questions: mock.sections.single.questions, at: 1)));
            expect(tester.takeException(), isNull);
          }
          mockEnglish.value = true;
        }
        await tester.pumpWidget(MaterialApp(
            theme: hanoraTheme(), home: MockReport(mock: mock, sections: mock.sections, answers: answers)));
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('the front page of every exam opens both tests', (tester) async {
    tester.view.physicalSize = const Size(640, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() async {
      try {
        await app.init();
      } catch (_) {} // no server in a test
    });
    for (final lang in ['en', 'ru', 'tg']) {
      app.lang = lang;
      for (var level = 1; level <= 6; level++) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(MaterialApp(theme: hanoraTheme(), home: MockIntro(level: level)));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
        await tester.pump(const Duration(seconds: 1));
        for (final paper in [2, 1]) {
          await tester.tap(find.text('${app.t('mock_test')} $paper'));
          await tester.pump(const Duration(seconds: 1));
          expect(tester.takeException(), isNull, reason: 'HSK $level $lang');
        }
      }
      for (var level = 101; level <= 105; level++) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(MaterialApp(theme: hanoraTheme(), home: MockIntro(level: level)));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.text(app.t('csca_start')));
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 400));
        }
        await tester.tap(find.text(app.t('start')));
        await tester.pump(const Duration(seconds: 1));
        if (level <= 103) {
          await tester.tap(find.text('EN'));
          await tester.pump(const Duration(seconds: 1));
        }
        expect(tester.takeException(), isNull, reason: 'CSCA $level $lang');
      }
    }
  });
}
