/* The voice of the HSK words: the text-to-speech engine of the system
   reads the hanzi, no audio file travels with the app ( a recorded
   voice of the 11 000 words would weigh some 70 megabytes and raise
   the question of the redistribution rights of the speaker ). When the
   device has no Chinese voice the speaker stays silent and the screen
   says it.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter_tts/flutter_tts.dart';

/* one shared instance: the screen and the stroke dialog speak through
   the same engine */
final hskSpeech = HskSpeech();

class HskSpeech {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;
  bool _available = false;

  /* the Chinese voice of the system, checked once: the languages the
     engine lists tell whether a zh voice sits on the device; an empty
     list leaves the doubt, the reading is tried anyway; the rate sits
     under the normal speed, the learner follows the tones. The plugin
     ships no Linux engine: the reading stays silent on that platform,
     the message of the screen says it */
  Future<bool> ensureChineseVoice() async {
    if (_ready) return _available;
    _ready = true;
    if (defaultTargetPlatform == TargetPlatform.linux) {
      return _available = false;
    }
    try {
      final languages = await _tts.getLanguages;
      final list = (languages as List).whereType<String>().toList();
      if (list.isNotEmpty &&
          !list.any((l) => l.toLowerCase().startsWith('zh'))) {
        return _available = false;
      }
      await _tts.setLanguage('zh-CN');
      await _tts.setSpeechRate(0.42);
      await _tts.setPitch(1.0);
      return _available = true;
    } catch (_) {
      return _available = false;
    }
  }

  /* read one word: the reading in course stops first, the engine
     never queues the taps */
  Future<bool> speak(String hanzi) async {
    if (!await ensureChineseVoice()) return false;
    try {
      await _tts.stop();
      await _tts.speak(hanzi);
      return true;
    } catch (_) {
      return false;
    }
  }
}
