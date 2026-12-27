import 'dart:math';
import 'dart:typed_data';

/// Finds the melody of a voice and compares it with the four tones.
/// Everything happens on the phone. The recording is never saved or sent.

const sampleRate = 16000;
const _hop = 160; // 10 ms
const _frame = 640; // 40 ms

/// The shape of each tone on the five steps used in textbooks: 55, 35, 214, 51.
const _shapes = <int, List<double>>{
  1: [5, 5, 5, 5, 5],
  2: [3, 3.1, 3.5, 4.2, 5],
  3: [2.2, 1.4, 1, 1.6, 3.2],
  4: [5, 4.4, 3.4, 2.1, 1],
};

/// Inside a word the third tone stays low and does not come up again.
const _halfThird = [2.4, 1.7, 1.2, 1.0, 1.0];
const points = 24;

/// One spoken syllable: its line, the tone it sounds like, and a score.
class Said {
  Said(this.want, this.line, this.heard, this.score);
  final int want; // 0 = light syllable, not judged
  final List<double> line; // in steps, the middle is 0
  final int heard;
  final int score;
}

class SpeechResult {
  SpeechResult(this.syllables);
  final List<Said> syllables; // empty when no voice was found
  bool get heardNothing => syllables.isEmpty;
  int get score {
    final j = syllables.where((s) => s.want > 0).toList();
    return j.isEmpty ? 0 : (j.fold(0, (a, s) => a + s.score) / j.length).round();
  }
}

/// The tones as they are really spoken: before another third tone, the third
/// tone turns into the second (你好 is said "ní hǎo").
List<int> spokenTones(List<int> tones) => [
      for (var i = 0; i < tones.length; i++)
        tones[i] == 3 && i + 1 < tones.length && tones[i + 1] == 3 ? 2 : tones[i]
    ];

/// The line to aim at, in steps around 0.
List<double> targetLine(int tone, {required bool last}) {
  final s = tone == 3 && !last ? _halfThird : _shapes[tone] ?? _shapes[1]!;
  final line = [for (var i = 0; i < points; i++) _at(s, i / (points - 1))];
  final mid = _mean(line);
  return [for (final v in line) v - mid];
}

double _at(List<double> s, double t) {
  final x = t.clamp(0.0, 1.0) * (s.length - 1);
  final i = x.floor().clamp(0, s.length - 2);
  return s[i] + (s[i + 1] - s[i]) * (x - i);
}

double _mean(List<double> v) => v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;

/// 16-bit sound from the microphone to numbers between -1 and 1.
Float64List samplesOf(Uint8List bytes) {
  final d = ByteData.sublistView(bytes);
  final out = Float64List(bytes.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = d.getInt16(i * 2, Endian.little) / 32768;
  }
  return out;
}

/// Loudness of a small piece of sound.
double loudness(Float64List x) {
  var e = 0.0;
  for (final v in x) {
    e += v * v;
  }
  return x.isEmpty ? 0 : sqrt(e / x.length);
}

/// Called in the background with [sound bytes, tones].
SpeechResult judge((Uint8List, List<int>) job) {
  final x = samplesOf(job.$1);
  final want = spokenTones(job.$2);
  final n = max(0, (x.length - _frame - 330) ~/ _hop);
  if (n < 12) return SpeechResult([]);
  final pitch = List<double>.filled(n, 0), loud = List<double>.filled(n, 0);
  for (var i = 0; i < n; i++) {
    var e = 0.0;
    for (var k = 0; k < _frame; k++) {
      final v = x[i * _hop + k];
      e += v * v;
    }
    loud[i] = sqrt(e / _frame);
  }
  final top = loud.reduce(max);
  if (top < .008) return SpeechResult([]);
  for (var i = 0; i < n; i++) {
    if (loud[i] > top * .1) pitch[i] = _pitch(x, i * _hop);
  }
  _repair(pitch);

  // Only the voiced part counts, from the first to the last clear sound.
  final voiced = [for (var i = 0; i < n; i++) if (pitch[i] > 0) i];
  if (voiced.length < 10) return SpeechResult([]);
  final cuts = _cut(voiced, loud, want.length);
  final out = <Said>[];
  for (var s = 0; s < want.length; s++) {
    final part = [for (final i in voiced) if (i >= cuts[s] && i < cuts[s + 1]) i];
    if (part.length < 5) {
      out.add(Said(want[s], const [], 0, 0));
      continue;
    }
    // The first and last moments of a syllable slide, so they are left out.
    final trim = part.length ~/ 10;
    final core = part.sublist(trim, part.length - trim);
    final steps = [for (final i in core) 12 * log(pitch[i] / 100) / ln2 / 2.2];
    final line = _smooth([for (var k = 0; k < points; k++) _at(steps, k / (points - 1))]);
    final mid = _mean(line);
    final own = [for (final v in line) v - mid];
    out.add(_compare(want[s], own, last: s == want.length - 1));
  }
  return SpeechResult(out);
}

Said _compare(int want, List<double> own, {required bool last}) {
  if (want == 0) return Said(0, own, 0, 0);
  var heard = 1;
  var best = double.infinity;
  final far = <int, double>{};
  for (var t = 1; t <= 4; t++) {
    far[t] = _distance(own, targetLine(t, last: last));
    // A low, slightly falling third tone is right at the end of a word too.
    if (t == 3) far[t] = min(far[t]!, _distance(own, targetLine(t, last: false)) + (last ? .12 : 0));
    if (far[t]! < best) {
      best = far[t]!;
      heard = t;
    }
  }
  var score = (100 - 62 * max(0.0, far[want]! - .18)).round().clamp(5, 100);
  if (heard != want) score = min(score, 58);
  return Said(want, own, heard, score);
}

/// Voices have different ranges, so the line may be stretched a little.
double _distance(List<double> own, List<double> target) {
  var best = double.infinity;
  for (var k = .35; k <= 1.45; k += .1) {
    var e = 0.0;
    for (var i = 0; i < points; i++) {
      final d = own[i] - target[i] * k;
      e += d * d;
    }
    best = min(best, sqrt(e / points) + (k - 1).abs() * .12);
  }
  return best;
}

/// Splits the word into syllables at the quietest places.
List<int> _cut(List<int> voiced, List<double> loud, int parts) {
  final from = voiced.first, to = voiced.last + 1;
  final cuts = <int>[from];
  final size = (to - from) / parts;
  for (var p = 1; p < parts; p++) {
    final centre = from + size * p;
    var at = centre.round();
    var low = double.infinity;
    for (var i = (centre - size * .35).round(); i <= (centre + size * .35).round(); i++) {
      if (i <= from || i >= to) continue;
      final v = loud[i] * (1 + .25 * ((i - centre).abs() / size));
      if (v < low) {
        low = v;
        at = i;
      }
    }
    cuts.add(max(at, cuts.last + 1));
  }
  return cuts..add(to);
}

/// The pitch of one frame in Hz, or 0. A normalised difference, as in YIN.
double _pitch(Float64List x, int at) {
  const low = 32, high = 320; // 500 Hz down to 50 Hz
  var sum = 0.0;
  var found = -1;
  final norm = List<double>.filled(high + 2, 1);
  for (var lag = 1; lag <= high; lag++) {
    var e = 0.0;
    for (var k = 0; k < _frame; k += 2) {
      final v = x[at + k] - x[at + k + lag];
      e += v * v;
    }
    sum += e;
    norm[lag] = sum == 0 ? 1 : e * lag / sum;
    if (lag > low && norm[lag - 1] < .2 && norm[lag] >= norm[lag - 1]) {
      found = lag - 1;
      break;
    }
  }
  if (found < 0) {
    // No clear answer: take the best one if it is good enough.
    found = low + 1;
    for (var lag = low + 2; lag < high; lag++) {
      if (norm[lag] < norm[found]) found = lag;
    }
    if (norm[found] > .35) return 0;
  }
  final a = norm[found - 1], b = norm[found], c = norm[found + 1];
  final bend = a - 2 * b + c;
  final shift = bend == 0 ? 0.0 : (.5 * (a - c) / bend).clamp(-.5, .5);
  return sampleRate / (found + shift);
}

/// Removes single wrong frames and jumps to double or half the pitch.
void _repair(List<double> p) {
  final all = [for (final v in p) if (v > 0) v]..sort();
  if (all.isEmpty) return;
  final mid = all[all.length ~/ 2];
  for (var i = 0; i < p.length; i++) {
    if (p[i] <= 0) continue;
    while (p[i] > mid * 1.85) {
      p[i] /= 2;
    }
    while (p[i] < mid / 1.95) {
      p[i] *= 2;
    }
  }
  final old = List<double>.of(p);
  for (var i = 2; i < p.length - 2; i++) {
    if (old[i] <= 0) continue;
    final near = [for (var k = i - 2; k <= i + 2; k++) if (old[k] > 0) old[k]]..sort();
    if (near.length < 3) {
      p[i] = 0; // a lonely click, not a voice
    } else {
      p[i] = near[near.length ~/ 2];
    }
  }
}

List<double> _smooth(List<double> v) => [
      for (var i = 0; i < v.length; i++)
        _mean(v.sublist(max(0, i - 1), min(v.length, i + 2)))
    ];
