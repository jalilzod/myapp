// Store pictures of the real app. In the app folder:  flutter test test/store_shots.dart
// Result: store/shots/<iphone_large | iphone_medium | android>_<language>/1.png to 8.png
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hanora/content.dart';
import 'package:hanora/exercises.dart';
import 'package:hanora/main.dart';
import 'package:hanora/screens/china.dart';
import 'package:hanora/screens/dictionary.dart';
import 'package:hanora/screens/exam.dart';
import 'package:hanora/screens/journey.dart';
import 'package:hanora/screens/runner.dart';
import 'package:hanora/state.dart';
import 'package:hanora/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Device {
  const Device(this.name, this.size, this.screen, this.ios);
  final String name;
  final Size size; // pixels of the finished picture
  final Size screen; // the app's own size inside the phone
  final bool ios;
}

const devices = [
  Device('iphone_large', Size(1320, 2868), Size(402, 874), true),
  Device('iphone_medium', Size(1206, 2622), Size(402, 874), true),
  Device('android', Size(1080, 1920), Size(412, 760), false),
];

class Shot {
  const Shot(this.sign, this.colors, this.en, this.ru, this.page, {this.act, this.dark = false, this.cub});
  final String sign; // large brush character behind the phone
  final List<Color> colors;
  final String en, ru;
  final Widget Function() page;
  final Future<void> Function(WidgetTester)? act;
  final bool dark;
  final String? cub;
}

Article _story(String id) => app.content.articles.firstWhere((a) => a.id == id);

Future<void> _tab(WidgetTester t, String key) async {
  await t.tap(find.text(app.t(key)).last, warnIfMissed: false);
  await t.pump(const Duration(milliseconds: 600));
}

final shots = <Shot>[
  Shot('学', const [Color(0xFF5B8BFF), Color(0xFF1C37B4)], 'Learn Chinese on a\njourney across China', 'Учите китайский\nв пути по Китаю', () => const _Map()),
  Shot('声', const [Color(0xFFFF7A55), Color(0xFFB81F2C)], 'See and hear\nevery tone', 'Тоны можно видеть\nи слышать',
      () => Runner(title: '', kind: 'unit', ref: 'greet:0', make: () {
            final m = ExMaker(1);
            return [for (final w in ['朋友', '老师', '学生']) m.meaning(app.content.words[w]!)];
          }),
      act: (t) async {
        await t.tap(find.text(app.tr(app.content.words['朋友']!.t)).last, warnIfMissed: false);
        await t.pump(const Duration(milliseconds: 100));
        await t.pump(const Duration(seconds: 1));
      }),
  Shot('写', const [Color(0xFF2CC4A2), Color(0xFF0B6A5E)], 'Write it\nstroke by stroke', 'Пишите\nчерта за чертой', () => WordPage(app.content.words['朋友']!)),
  Shot('读', const [Color(0xFFB07AF0), Color(0xFF5A2FA8)], 'Read stories\nin easy Chinese', 'Истории на простом\nкитайском',
      () => ArticlePage(_story('zhongqiu')),
      act: (t) async {
        await app.setStoryView(chinese: true, pinyin: true);
        await t.pump();
        await t.drag(find.byType(ListView).last, const Offset(0, -260), warnIfMissed: false);
        await t.pump(const Duration(milliseconds: 600));
      }),
  Shot('城', const [Color(0xFFFFB24A), Color(0xFFD0561C)], '220 stories and\nguides to China', '220 историй\nи гидов о Китае', () => const Shell(),
      act: (t) async {
        await _tab(t, 'china');
        await _tab(t, 's_city');
      }),
  Shot('玩', const [Color(0xFFFF7FB0), Color(0xFFB3246E)], 'Play, and\nremember more', 'Играйте\nи запоминайте', () => const Shell(), act: (t) => _tab(t, 'games')),
  Shot('考', const [Color(0xFF45B8E8), Color(0xFF0E5C9C)], 'Practise for\nthe HSK exam', 'Готовьтесь\nк экзамену HSK', () => const ExamStart()),
  Shot('夜', const [Color(0xFF3A4DB0), Color(0xFF0A1038)], 'Learn at night\nwith dark mode', 'Тёмная тема\nдля вечера', () => const Shell(), dark: true),
];

void main() {
  final frame = GlobalKey();

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await app.init();
    await app.content.loadStrokes();
    app.voice.available = true;
    app.reminderAt = 19 * 60;
    app.onboarded = true;
    app.username = 'hanora_fan';
    // An example learner after a few weeks.
    final now = DateTime.now();
    for (final u in app.content.units.take(5)) {
      for (var i = 0; i < u.lessons; i++) {
        app.done.add('${u.id}:$i');
      }
      for (final (i, w) in u.words.indexed) {
        app.words[w.id] = WordState(1 + i % 5, now.add(Duration(days: 1 + i % 6)));
      }
    }
    app.words['朋友'] = WordState(4, now.add(const Duration(days: 3)));
    for (final s in ['beijing', 'chengdu', 'zhongqiu', 'cha', 'libai', 'jingdizhiwa', 'chunjie']) {
      app.readStories.add(s);
    }
    // All fonts of the app, with the icons.
    final fonts = await rootBundle.loadString('FontManifest.json');
    for (final m in RegExp(r'"family":"([^"]+)","fonts":\[(.*?)\]').allMatches(fonts.replaceAll(RegExp(r'\s'), ''))) {
      final loader = FontLoader(m[1]!);
      for (final a in RegExp(r'"asset":"([^"]+)"').allMatches(m[2]!)) {
        loader.addFont(rootBundle.load(Uri.decodeFull(a[1]!)));
      }
      await loader.load();
    }
  });

  for (final d in devices) {
    for (final lang in ['en', 'ru']) {
      for (final (n, s) in shots.indexed) {
        testWidgets('${d.name} $lang ${n + 1}', (tester) async {
          debugDisableShadows = false;
          try {
            tester.view.physicalSize = d.size;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            app.lang = lang;
            app.look = s.dark ? 'dark' : 'light';
            app.storyChinese = false;
            await tester.pumpWidget(_Poster(d, s, lang, frame));
            await tester.pump(const Duration(milliseconds: 500));
            await _pictures(tester);
            await s.act?.call(tester);
            await _pictures(tester);
            for (var i = 0; i < 6; i++) {
              await tester.pump(const Duration(milliseconds: 600));
            }
            await tester.runAsync(() => _save(frame, '../store/shots/${d.name}_$lang/${n + 1}.png'));
            await tester.pumpWidget(const SizedBox());
            await tester.pump(const Duration(seconds: 5));
          } finally {
            debugDisableShadows = true;
          }
        });
      }
    }
  }
}

/// Pictures load in the background, so wait for each one.
Future<void> _pictures(WidgetTester tester) async {
  final list = tester.widgetList<Image>(find.byType(Image, skipOffstage: false)).toList();
  final context = tester.element(find.byType(_Poster));
  await tester.runAsync(() async {
    for (final i in list) {
      await precacheImage(i.image, context, onError: (_, __) {});
    }
  });
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _save(GlobalKey key, String path) async {
  final box = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await box.toImage();
  final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(_png(data, image.width, image.height));
  image.dispose();
}

/// PNG without transparency: both stores refuse an alpha channel.
Uint8List _png(Uint8List rgba, int w, int h) {
  final raw = Uint8List(h * (1 + w * 3));
  var o = 0, i = 0;
  for (var y = 0; y < h; y++) {
    raw[o++] = 0;
    for (var x = 0; x < w; x++) {
      raw[o++] = rgba[i];
      raw[o++] = rgba[i + 1];
      raw[o++] = rgba[i + 2];
      i += 4;
    }
  }
  final table = List<int>.generate(256, (n) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = c.isOdd ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
    return c;
  });
  final out = BytesBuilder()..add([137, 80, 78, 71, 13, 10, 26, 10]);
  void chunk(String type, List<int> body) {
    final all = [...type.codeUnits, ...body];
    var crc = 0xFFFFFFFF;
    for (final b in all) {
      crc = table[(crc ^ b) & 255] ^ (crc >> 8);
    }
    Uint8List four(int v) => (ByteData(4)..setUint32(0, v)).buffer.asUint8List();
    out
      ..add(four(body.length))
      ..add(all)
      ..add(four(crc ^ 0xFFFFFFFF));
  }

  final head = ByteData(13)
    ..setUint32(0, w)
    ..setUint32(4, h)
    ..setUint8(8, 8)
    ..setUint8(9, 2);
  chunk('IHDR', head.buffer.asUint8List());
  chunk('IDAT', zlib.encode(raw));
  chunk('IEND', const []);
  return out.toBytes();
}

/// The lesson map, a little way down the road.
class _Map extends StatelessWidget {
  const _Map();
  @override
  Widget build(BuildContext context) {
    final units = app.content.units.where((u) => u.level == 1).toList();
    final next = units.firstWhere((u) => app.doneIn(u) < u.lessons);
    return Scaffold(
      body: SingleChildScrollView(
        controller: ScrollController(initialScrollOffset: 300),
        child: Column(children: journey(context, 1, units, next)),
      ),
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster(this.d, this.s, this.lang, this.frame);
  final Device d;
  final Shot s;
  final String lang;
  final GlobalKey frame;

  @override
  Widget build(BuildContext context) {
    final w = d.size.width, h = d.size.height;
    final top = h * .185, phoneH = h * .785, edge = w * .016;
    final phoneW = (phoneH - edge * 2) * d.screen.width / d.screen.height + edge * 2;
    final round = phoneW * (d.ios ? .135 : .085);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: hanoraTheme(),
      home: RepaintBoundary(
        key: frame,
        child: Material(
          color: s.colors.last,
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: _Rays(s.colors))),
            Positioned(
                right: -w * .1,
                top: -h * .035,
                child: Text(s.sign, style: brush(w * .72, color: Colors.white.withAlpha(38)))),
            Positioned(
              left: w * .06,
              right: w * .06,
              top: h * .035,
              height: h * .135,
              child: FittedBox(
                child: Text(lang == 'ru' ? s.ru : s.en,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontFamily: 'Onest', fontSize: 100, height: 1.14, fontWeight: FontWeight.w900, color: Colors.white)),
              ),
            ),
            Positioned(
              left: (w - phoneW) / 2,
              top: top,
              width: phoneW,
              height: phoneH,
              child: Container(
                padding: EdgeInsets.all(edge),
                decoration: BoxDecoration(
                    color: const Color(0xFF0A0D1E),
                    borderRadius: BorderRadius.circular(round),
                    border: Border.all(color: const Color(0xFF4A5278), width: w * .003),
                    boxShadow: [
                      BoxShadow(color: const Color(0x73060A24), blurRadius: w * .07, offset: Offset(0, w * .035))
                    ]),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(round - edge),
                  child: FittedBox(
                    fit: BoxFit.fill,
                    child: SizedBox.fromSize(
                      size: d.screen,
                      child: Stack(children: [
                        MediaQuery(
                          data: MediaQueryData(
                              size: d.screen,
                              devicePixelRatio: 3,
                              padding: EdgeInsets.only(top: d.ios ? 54 : 34, bottom: d.ios ? 24 : 10)),
                          child: Navigator(onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => s.page())),
                        ),
                        Positioned(
                          top: d.ios ? 13 : 11,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Container(
                                width: d.ios ? 112 : 15,
                                height: d.ios ? 32 : 15,
                                decoration:
                                    BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(20))),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
            if (s.cub != null)
              Positioned(
                  right: 0, bottom: -h * .012, width: w * .3, child: Image.asset('assets/art/cub_${s.cub}.png')),
          ]),
        ),
      ),
    );
  }
}

class _Rays extends CustomPainter {
  _Rays(this.colors);
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size, mid = Offset(size.width / 2, size.height * .42);
    canvas.drawRect(
        all, Paint()..shader = ui.Gradient.radial(mid, size.height * .62, colors));
    final ray = Paint()..color = const Color(0x12FFFFFF);
    for (var i = 0; i < 20; i++) {
      canvas.drawArc(Rect.fromCircle(center: mid, radius: size.height), i * .31416, .15708, true, ray);
    }
  }

  @override
  bool shouldRepaint(_Rays old) => false;
}
