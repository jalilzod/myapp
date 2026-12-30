import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';

/// Recorded voices: a woman for words and sentences, a man for the stories.
/// The recordings are in assets/voice, many in one file (see tools/voice_pack.py).
/// The phone's own voice speaks only when something has no recording.
class Voice {
  /// The sets of recordings and how many files each has: '' is 00.bin to 63.bin
  /// (version 2.2), 'a' is a00.bin to a15.bin (version 2.3), 'b' and 'c' the exams (2.4 and 2.5).
  static const sets = {'': 64, 'a': 16, 'b': 8, 'c': 8, 'd': 16};

  final FlutterTts _tts = FlutterTts();
  AudioPlayer? _player;
  Directory? _dir;
  File? _last;
  bool _phone = false; // the phone's own voice is speaking
  int _turn = 0; // a new sound or a stop makes the older one end
  Completer<void>? _halt;

  /// Files opened last, so a story doesn't read the same file twice.
  final Map<String, (Map<String, dynamic>, ByteData, int)> _open = {};

  static final _signs = RegExp(r'[^\u3400-\u9fffA-Za-z0-9]');

  /// The name of a recording: the text without signs. Stories have their own voice.
  /// The round zero of a year, alone, is said like 零.
  static String keyOf(String text, {bool story = false}) =>
      text == '〇' ? '零' : '${story ? 's:' : ''}${text.replaceAll(_signs, '')}';

  /// The file a recording is in: FNV-1a, the same as in tools/voice_pack.py.
  static int packOf(String key, [int packs = 64]) {
    var h = 0x811c9dc5;
    for (final b in utf8.encode(key)) {
      h = ((h ^ b) * 0x01000193) & 0xffffffff;
    }
    return h % packs;
  }

  static final _context = AudioContext(
    // Play even when the phone's silent switch is on, and let music go on.
    iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback, options: const {AVAudioSessionOptions.mixWithOthers}),
    android: const AudioContextAndroid(
        contentType: AndroidContentType.speech, audioFocus: AndroidAudioFocus.gainTransientMayDuck),
  );

  Future<void> init() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _tts.setSharedInstance(true);
        await _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback,
            [IosTextToSpeechAudioCategoryOptions.mixWithOthers]);
      }
      await _tts.setLanguage('zh-CN');
    } catch (e) {
      debugPrint('No Chinese phone voice: $e');
    }
  }

  /// The sound of one recording, or null when there is none.
  Future<Uint8List?> clip(String key) async {
    if (key.isEmpty || key == 's:') return null;
    for (final MapEntry(key: set, value: packs) in sets.entries) {
      final pack = await _pack('$set${packOf(key, packs).toString().padLeft(2, '0')}');
      final at = pack?.$1[key] as List?;
      if (pack == null || at == null) continue;
      return pack.$2.buffer.asUint8List(pack.$2.offsetInBytes + pack.$3 + (at[0] as int), at[1] as int);
    }
    return null;
  }

  Future<(Map<String, dynamic>, ByteData, int)?> _pack(String n) async {
    final open = _open[n];
    if (open != null) return open;
    try {
      final data = await rootBundle.load('assets/voice/$n.bin');
      final head = data.getUint32(0, Endian.little);
      final index = jsonDecode(utf8.decode(data.buffer.asUint8List(data.offsetInBytes + 4, head)));
      final pack = (index as Map<String, dynamic>, data, 4 + head);
      if (_open.length >= 6) _open.remove(_open.keys.first);
      _open[n] = pack;
      return pack;
    } catch (e) {
      debugPrint('No recordings: $e');
      return null;
    }
  }

  Future<void> say(String text, {bool slow = false, bool story = false}) async {
    // A Chinese name is two recordings: the family name and the given name.
    if (!story && text.length == 3 && await clip(keyOf(text)) == null) {
      final parts = [text.substring(0, 1), text.substring(1)];
      if (await clip(keyOf(parts[0])) != null && await clip(keyOf(parts[1])) != null) {
        return sayAll(parts, slow: slow, pause: Duration.zero);
      }
    }
    return sayAll([text], slow: slow, story: story);
  }

  /// Reads several texts one after another. [pause] is the silence between them.
  Future<void> sayAll(List<String> texts,
      {bool slow = false, bool story = false, Duration pause = const Duration(milliseconds: 260)}) async {
    final turn = ++_turn;
    await _quiet();
    if (turn != _turn) return;
    final halt = _halt = Completer<void>();
    for (var i = 0; i < texts.length; i++) {
      final sound = await clip(keyOf(texts[i], story: story)) ?? await clip(keyOf(texts[i], story: !story));
      if (turn != _turn) return;
      if (sound == null || !await _play(sound, i, slow, turn, halt)) {
        if (turn != _turn) return;
        // No recording: the phone says this text and everything after it.
        await _speak(texts.skip(i).join(), slow);
        return;
      }
      if (turn != _turn) return;
      if (i + 1 < texts.length && pause > Duration.zero) await Future<void>.delayed(pause);
      if (turn != _turn) return;
    }
  }

  /// Plays the lines of an exam: text, man's voice or not, silence before it.
  /// True when all of it was heard to the end.
  Future<bool> play(List<(String, bool, int)> lines, {void Function(int)? onLine}) async {
    final turn = ++_turn;
    await _quiet();
    if (turn != _turn) return false;
    final halt = _halt = Completer<void>();
    for (var i = 0; i < lines.length; i++) {
      final (text, man, wait) = lines[i];
      final sound = await clip(keyOf(text, story: man)) ?? await clip(keyOf(text, story: !man));
      if (wait > 0) await Future.any<void>([Future<void>.delayed(Duration(milliseconds: wait)), halt.future]);
      if (turn != _turn) return false;
      onLine?.call(i);
      if (sound == null || !await _play(sound, i, false, turn, halt)) {
        if (turn != _turn) return false;
        await _speak(text, false);
        await Future.any<void>([Future<void>.delayed(Duration(milliseconds: 600 + 260 * text.length)), halt.future]);
      }
      if (turn != _turn) return false;
    }
    return true;
  }

  /// Plays one recording to its end. False when it can't be played.
  Future<bool> _play(Uint8List sound, int i, bool slow, int turn, Completer<void> halt) async {
    try {
      final dir = _dir ??= await getTemporaryDirectory();
      // Always a new name: the player keeps the old sound when a name repeats.
      final file = File('${dir.path}/hanora_voice_${turn}_$i.mp3');
      await file.writeAsBytes(sound, flush: true);
      if (turn != _turn) return true;
      final player = _player ??= AudioPlayer();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setPlaybackRate(slow ? .65 : 1);
      final end = player.onPlayerComplete.first;
      unawaited(end.catchError((_) {}));
      if (turn != _turn) return true;
      await player.play(DeviceFileSource(file.path), ctx: _context);
      if (turn != _turn) {
        await player.stop();
        return true;
      }
      final old = _last;
      _last = file;
      if (old != null && old.path != file.path) unawaited(old.delete().then<void>((_) {}, onError: (_) {}));
      await Future.any<void>([end, halt.future]).timeout(const Duration(seconds: 40), onTimeout: () {});
      return true;
    } catch (e) {
      debugPrint('Recording not played: $e');
      return false;
    }
  }

  Future<void> _speak(String text, bool slow) async {
    _phone = true;
    try {
      await _tts.setSpeechRate(slow ? 0.22 : 0.42);
      await _tts.speak(text);
    } catch (e) {
      debugPrint('Voice failed: $e');
    }
  }

  Future<void> stop() {
    _turn++;
    return _quiet();
  }

  Future<void> _quiet() async {
    if (_halt?.isCompleted == false) _halt!.complete();
    try {
      await _player?.stop();
    } catch (_) {}
    if (!_phone) return;
    _phone = false;
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
