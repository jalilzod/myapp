import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:record/record.dart';

import '../content.dart';
import '../pitch.dart';
import '../state.dart';
import '../theme.dart';
import '../tones.dart';

/// What to say: a word of the lessons, a sentence word or a Chinese name.
class ToSay {
  const ToSay(this.zh, this.py, this.meaning);
  ToSay.word(Word w) : this(w.id, w.py, w.t);
  final String zh;
  final List<String> py;
  final Tr meaning;
}

const _bg = Color(0xFF0B1130);
const _card = Color(0xFF18214F);
const _soft = Color(0xFFB4BEE8);

enum _Step { ready, listening, thinking, done }

/// Say a word and see the line of your own voice over the right one.
class ToneCheck extends StatefulWidget {
  const ToneCheck({super.key, this.only});
  final ToSay? only;
  @override
  State<ToneCheck> createState() => _ToneCheckState();
}

class _ToneCheckState extends State<ToneCheck> {
  AudioRecorder? recorder; // made when the microphone is first used
  final sound = BytesBuilder();
  StreamSubscription<Uint8List>? stream;
  Timer? limit;
  late final List<ToSay> list = widget.only != null ? [widget.only!] : _pick();
  int at = 0;
  _Step step = _Step.ready;
  SpeechResult? result;
  bool denied = false;
  double level = 0;
  int loud = 0, quiet = 0; // milliseconds
  int best = 0;

  ToSay get say => list[at];
  List<int> get tones => [for (final p in say.py) toneOf(p)];

  /// Short words the user has met, with clear tones and no erhua.
  List<ToSay> _pick() {
    bool fits(Word w) => w.py.length <= 2 && w.py.every((p) => toneOf(p) > 0) && w.py.length == w.id.length;
    final known = app.content.words.values.where((w) => app.words.containsKey(w.id) && fits(w)).toList()..shuffle();
    final other = app.content.wordsUpTo(1).where((w) => !app.words.containsKey(w.id) && fits(w)).toList()..shuffle();
    return [for (final w in [...known.take(12), ...other].take(20)) ToSay.word(w)];
  }

  @override
  void dispose() {
    limit?.cancel();
    stream?.cancel();
    unawaited(recorder?.dispose());
    app.voice.stop();
    super.dispose();
  }

  Future<void> _start() async {
    await app.voice.stop();
    try {
      final mic = recorder ??= AudioRecorder();
      if (!await mic.hasPermission()) {
        if (mounted) setState(() => denied = true);
        return;
      }
      sound.clear();
      loud = quiet = 0;
      final s = await mic.startStream(
          const RecordConfig(encoder: AudioEncoder.pcm16bits, sampleRate: sampleRate, numChannels: 1));
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      stream = s.listen(_hear);
      limit = Timer(const Duration(milliseconds: 4500), _finish);
      setState(() {
        denied = false;
        result = null;
        step = _Step.listening;
      });
    } catch (e) {
      debugPrint('Microphone failed: $e');
      if (mounted) setState(() => denied = true);
    }
  }

  void _hear(Uint8List bytes) {
    if (step != _Step.listening || bytes.length < 2) return;
    final even = bytes.length.isEven ? bytes : Uint8List.sublistView(bytes, 0, bytes.length - 1);
    sound.add(Uint8List.fromList(even));
    final v = loudness(samplesOf(Uint8List.fromList(even)));
    final ms = even.length ~/ (sampleRate * 2 ~/ 1000);
    if (v > .02) {
      loud += ms;
      quiet = 0;
    } else {
      quiet += ms;
    }
    if (mounted) setState(() => level = (v * 9).clamp(0.0, 1.0));
    // Stop by itself when the word is over.
    if (loud > 180 && quiet > 550) _finish();
  }

  Future<void> _finish() async {
    if (step != _Step.listening) return;
    limit?.cancel();
    setState(() {
      step = _Step.thinking;
      level = 0;
    });
    try {
      await recorder?.stop();
    } catch (e) {
      debugPrint('Microphone did not stop: $e');
    }
    await stream?.cancel();
    stream = null;
    final r = await compute(judge, (sound.takeBytes(), tones));
    if (!mounted) return;
    if (!r.heardNothing && r.score >= 80) HapticFeedback.heavyImpact();
    setState(() {
      result = r;
      if (r.score > best) best = r.score;
      step = _Step.done;
    });
  }

  void _next() {
    app.voice.stop();
    setState(() {
      at = (at + 1) % list.length;
      result = null;
      best = 0;
      step = _Step.ready;
    });
  }

  String get _advice {
    final r = result!;
    if (r.heardNothing) return app.t('tc_nothing');
    for (final s in r.syllables) {
      if (s.want > 0 && s.line.isEmpty) return app.t('tc_nothing');
      if (s.want > 0 && s.heard != s.want) return app.t('tc_tip${s.want}');
    }
    return app.t(r.score >= 85 ? 'tc_great' : 'tc_good');
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
          backgroundColor: _bg,
          foregroundColor: Colors.white,
          title: Text(app.t('tone_check'), style: h2.copyWith(color: Colors.white))),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight - 24),
              child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Column(children: [
                  FittedBox(child: Text(say.zh, style: hanzi(84, color: Colors.white))),
                  Wrap(alignment: WrapAlignment.center, spacing: 12, children: [
                    for (final p in say.py)
                      Text(p,
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: darkTones[toneOf(p)])),
                  ]),
                  const SizedBox(height: 4),
                  Text(app.tr(say.meaning),
                      textAlign: TextAlign.center, style: body.copyWith(color: _soft)),
                  const SizedBox(height: 14),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    _hearButton(false),
                    const SizedBox(width: 10),
                    _hearButton(true),
                  ]),
                ]),
                const SizedBox(height: 18),
                _board(r),
                const SizedBox(height: 14),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: ConstrainedBox(
                    key: ValueKey('$step$denied$at'),
                    constraints: const BoxConstraints(minHeight: 92),
                    child: Center(child: _message(r)),
                  ),
                ),
                const SizedBox(height: 10),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const SizedBox(width: 62),
                  const SizedBox(width: 18),
                  _mic(),
                  const SizedBox(width: 18),
                  SizedBox(
                    width: 62,
                    child: list.length < 2
                        ? null
                        : IconButton.filled(
                            tooltip: app.t('next'),
                            style: IconButton.styleFrom(backgroundColor: _card, minimumSize: const Size(62, 62)),
                            onPressed: step == _Step.listening || step == _Step.thinking ? null : _next,
                            icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 28)),
                  ),
                ]),
                const SizedBox(height: 12),
                Text(app.t('tc_private'), textAlign: TextAlign.center, style: soft.copyWith(color: _soft, fontSize: 13)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _hearButton(bool slow) => TextButton.icon(
        style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: _card,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
        onPressed: step == _Step.listening ? null : () => app.voice.say(say.zh, slow: slow),
        icon: Icon(slow ? Icons.slow_motion_video_rounded : Icons.volume_up_rounded, size: 22),
        label: Text(app.t(slow ? 'tc_slow' : 'listen')),
      );

  Widget _board(SpeechResult? r) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(28)),
        child: Column(children: [
          SizedBox(
            height: 170,
            width: double.infinity,
            child: TweenAnimationBuilder<double>(
              key: ValueKey('$at${r.hashCode}'),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, t, __) => CustomPaint(painter: _LinesPainter(spokenTones(tones), r, t)),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 18, runSpacing: 4, alignment: WrapAlignment.center, children: [
            _key(const Color(0x66FFFFFF), app.t('tc_right_line')),
            _key(gold, app.t('tc_your_line')),
          ]),
        ]),
      );

  Widget _key(Color c, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 22, height: 6, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 7),
        Text(label, style: soft.copyWith(color: _soft)),
      ]);

  Widget _message(SpeechResult? r) {
    if (denied) return _text(app.t('tc_no_mic'));
    switch (step) {
      case _Step.ready:
        return _text(app.t('tc_start'));
      case _Step.listening:
        return _text(app.t('tc_listening'), big: true);
      case _Step.thinking:
        return const CircularProgressIndicator(color: gold);
      case _Step.done:
        if (r == null || r.heardNothing) return _text(app.t('tc_nothing'));
        return Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${r.score}',
              style: TextStyle(
                  fontSize: 46,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  color: r.score >= 80 ? darkTones[2] : r.score >= 60 ? gold : darkTones[4])),
          const SizedBox(height: 6),
          _text(_advice),
        ]);
    }
  }

  Widget _text(String t, {bool big = false}) => Text(t,
      textAlign: TextAlign.center,
      style: body.copyWith(color: Colors.white, fontSize: big ? 21 : 16.5, fontWeight: FontWeight.w700));

  Widget _mic() {
    final on = step == _Step.listening;
    return Semantics(
      button: true,
      label: app.t(on ? 'story_stop' : 'tc_speak'),
      child: GestureDetector(
        onTap: step == _Step.thinking ? null : on ? _finish : _start,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? const Color(0xFFFF5A46) : gold,
            boxShadow: [
              BoxShadow(
                  color: (on ? const Color(0xFFFF5A46) : gold).withAlpha(90), spreadRadius: on ? 6 + 26 * level : 4)
            ],
          ),
          child: Icon(on ? Icons.stop_rounded : Icons.mic_rounded, size: 46, color: on ? Colors.white : night),
        ),
      ),
    );
  }
}

/// The right line, wide and pale, and the user's own line on top of it.
class _LinesPainter extends CustomPainter {
  _LinesPainter(this.want, this.result, this.t);
  final List<int> want;
  final SpeechResult? result;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = const Color(0x1FFFFFFF);
    for (var i = 0; i < 5; i++) {
      canvas.drawRect(Rect.fromLTWH(0, size.height * (.08 + .21 * i), size.width, 1), grid);
    }
    final w = size.width / want.length;
    final said = result?.syllables ?? const <Said>[];
    for (var s = 0; s < want.length; s++) {
      final left = s * w + 16, wide = w - 32;
      if (want[s] == 0) {
        canvas.drawCircle(Offset(left + wide / 2, size.height / 2), 11, Paint()..color = const Color(0x66FFFFFF));
        continue;
      }
      // Tones that stay high or low are drawn high or low.
      final high = switch (want[s]) { 1 => 1.6, 3 => s < want.length - 1 ? -1.5 : -.9, _ => 0.0 };
      double y(double v) => size.height * (.5 - .21 * (v + high).clamp(-2.25, 2.25));
      _draw(canvas, targetLine(want[s], last: s == want.length - 1), left, wide, y, 1,
          Paint()
            ..color = darkTones[want[s]].withAlpha(105)
            ..strokeWidth = 24);
      if (s < said.length && said[s].line.isNotEmpty) {
        final part = (t * want.length - s).clamp(0.0, 1.0);
        if (part > 0) _draw(canvas, said[s].line, left, wide, y, part, Paint()..color = gold..strokeWidth = 7);
      }
    }
  }

  void _draw(Canvas canvas, List<double> line, double left, double wide, double Function(double) y, double part,
      Paint p) {
    final path = Path();
    final n = (line.length * part).ceil().clamp(2, line.length);
    for (var i = 0; i < n; i++) {
      final x = left + wide * i / (line.length - 1);
      i == 0 ? path.moveTo(x, y(line[i])) : path.lineTo(x, y(line[i]));
    }
    canvas.drawPath(
        path,
        p
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_LinesPainter old) => old.t != t || old.result != result || old.want != want;
}
