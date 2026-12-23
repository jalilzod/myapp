import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Speaks Chinese with the phone's own voice: free, offline, any sentence.
class Voice {
  final FlutterTts _tts = FlutterTts();
  bool available = true;

  Future<void> init() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _tts.setSharedInstance(true);
        // Play even when the phone's silent switch is on.
        await _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback,
            [IosTextToSpeechAudioCategoryOptions.mixWithOthers]);
      }
      final ok = await _tts.isLanguageAvailable('zh-CN');
      available = ok == true;
      await _tts.setLanguage('zh-CN');
    } catch (e) {
      available = false;
      debugPrint('No Chinese voice: $e');
    }
  }

  Future<void> say(String text, {bool slow = false}) async {
    try {
      await _tts.stop();
      await _tts.setSpeechRate(slow ? 0.22 : 0.42);
      await _tts.speak(text);
    } catch (e) {
      debugPrint('Voice failed: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
