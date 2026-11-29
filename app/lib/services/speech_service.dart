import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'browser.dart' as browser;

/// Speaks text in the reply language: browser voice first, server TTS as a fallback.
/// Callers must stop the microphone before calling [speak]; the app never listens
/// during playback.
class SpeechService {
  SpeechService(this._api);

  final ApiClient _api;
  final ValueNotifier<bool> speaking = ValueNotifier(false);

  Future<void> speak(String text, String language) async {
    if (text.trim().isEmpty || browser.pageHidden) return;
    speaking.value = true;
    try {
      if (await browser.hasVoiceFor(language)) {
        await browser.speakWithBrowser(text, language);
        return;
      }
      final audio = await _api.speech(text, language);
      if (audio != null) await browser.playAudio(audio.base64, audio.contentType);
    } catch (_) {
      // Speech is a convenience: the text is always shown on screen.
    } finally {
      speaking.value = false;
    }
  }

  void stop() {
    browser.stopAllPlayback();
    speaking.value = false;
  }
}
