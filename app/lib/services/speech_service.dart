import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'browser.dart' as browser;

/// Speaks text in the reply language with a natural, human-sounding voice.
///
/// The server's Gemini voice comes first (warm and conversational); the browser's built-in
/// voice is the fallback when the server has no key, is slow or fails. Callers must stop the
/// microphone before calling [speak]; the app never listens during playback.
class SpeechService {
  SpeechService(this._api);

  final ApiClient _api;
  final ValueNotifier<bool> speaking = ValueNotifier(false);
  final Map<String, Future<SpeechAudio?>> _cache = {};

  Future<void> speak(String text, String language) async {
    if (text.trim().isEmpty || browser.pageHidden) return;
    speaking.value = true;
    try {
      final audio = await _naturalVoice(text, language);
      if (audio != null) {
        await browser.playAudio(audio.base64, audio.contentType);
      } else if (await browser.hasVoiceFor(language)) {
        await browser.speakWithBrowser(text, language);
      }
    } catch (_) {
      // Speech is a convenience: the text is always shown on screen.
    } finally {
      speaking.value = false;
    }
  }

  /// Fetch in advance so the next question plays without a wait.
  void prefetch(String text, String language) {
    unawaited(_naturalVoice(text, language).catchError((_) => null));
  }

  Future<SpeechAudio?> _naturalVoice(String text, String language) {
    final key = '$language|$text';
    return _cache[key] ??= _fetch(key, text, language);
  }

  Future<SpeechAudio?> _fetch(String key, String text, String language) async {
    if (_cache.length > 20) _cache.remove(_cache.keys.first);
    try {
      final audio = await _api.speech(text, language).timeout(const Duration(seconds: 15));
      if (audio == null) _cache.remove(key);
      return audio;
    } catch (_) {
      _cache.remove(key); // let a later attempt retry
      return null;
    }
  }

  void stop() {
    browser.stopAllPlayback();
    speaking.value = false;
  }
}
