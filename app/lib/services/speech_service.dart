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
  SpeechService(this._api, {DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  /// After a server failure (often the free tier's daily quota), stop asking the server
  /// for this long and use the browser voice, so one failure does not become a burst of them.
  static const serverCooldown = Duration(minutes: 5);

  final ApiClient _api;
  final DateTime Function() _now;
  final ValueNotifier<bool> speaking = ValueNotifier(false);
  final Map<String, Future<SpeechAudio?>> _cache = {};
  DateTime? _serverPausedUntil;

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
    final cached = _cache[key];
    if (cached != null) return cached;
    final pausedUntil = _serverPausedUntil;
    if (pausedUntil != null && _now().isBefore(pausedUntil)) return Future.value(null);
    return _cache[key] = _fetch(key, text, language);
  }

  Future<SpeechAudio?> _fetch(String key, String text, String language) async {
    if (_cache.length > 20) _cache.remove(_cache.keys.first);
    try {
      final audio = await _api.speech(text, language).timeout(const Duration(seconds: 15));
      // No audio means the server has no key: browser voice for the rest of the session.
      if (audio == null) {
        _serverPausedUntil = DateTime(9999);
        _cache.remove(key);
      }
      return audio;
    } catch (_) {
      _cache.remove(key); // a later attempt may retry, once the cooldown has passed
      _serverPausedUntil = _now().add(serverCooldown);
      return null;
    }
  }

  void stop() {
    browser.stopAllPlayback();
    speaking.value = false;
  }
}
