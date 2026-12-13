import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../core/voice_pick.dart';

/// Android and iOS versions of the browser-only capabilities: playing the Gemini voice,
/// the phone's own text-to-speech as the fallback voice, and whether the app is in the background.

/// Widget tests run on the Dart VM without platform plugins: behave like the stub there.
final bool _inTest = Platform.environment.containsKey('FLUTTER_TEST');

FlutterTts? _ttsInstance;
FlutterTts get _tts => _ttsInstance ??= FlutterTts()..awaitSpeakCompletion(true);
AudioPlayer? _player;
Completer<void>? _playing; // released by stopAllPlayback so callers never hang
final Map<String, Map<String, String>?> _voiceCache = {};

/// Best installed voice for [lang] ("hi" or "en"), scored like the browser voices.
Future<Map<String, String>?> _voiceFor(String lang) async {
  if (_voiceCache.containsKey(lang)) return _voiceCache[lang];
  final prefix = lang == 'hi' ? 'hi' : 'en';
  Map<String, String>? best;
  var bestScore = -1;
  try {
    final voices = (await _tts.getVoices as List?) ?? const [];
    for (final raw in voices) {
      if (raw is! Map) continue;
      final v = raw.map((k, val) => MapEntry('$k', '$val'));
      final name = v['name'] ?? '';
      final locale = v['locale'] ?? '';
      // Android's network voices ("hi-in-x-hia-network") are the natural-sounding ones.
      final local = v['network_required'] != '1' && !name.contains('network');
      final score = voiceScore(name, locale, local, prefix);
      if (score > bestScore) {
        best = {'name': name, 'locale': locale};
        bestScore = score;
      }
    }
  } catch (_) {
    best = null;
  }
  _voiceCache[lang] = best;
  return best;
}

Future<bool> hasVoiceFor(String lang) async {
  if (_inTest) return false;
  if (await _voiceFor(lang) != null) return true;
  try {
    return await _tts.isLanguageAvailable(lang == 'hi' ? 'hi-IN' : 'en-IN') == true;
  } catch (_) {
    return false;
  }
}

Future<void> speakWithBrowser(String text, String lang) async {
  if (_inTest) return;
  try {
    final voice = await _voiceFor(lang);
    await _tts.setLanguage(voice?['locale'] ?? (lang == 'hi' ? 'hi-IN' : 'en-IN'));
    if (voice != null) await _tts.setVoice(voice);
    await _tts.setSpeechRate(Platform.isIOS ? 0.48 : 0.45); // calm, unhurried
    await _tts.setPitch(1.0);
    final words = text.split(RegExp(r'\s+')).length;
    await _tts.speak(text).timeout(Duration(seconds: 4 + words), onTimeout: () => _tts.stop());
  } catch (_) {
    // Speech is a convenience: the text is always on screen.
  }
}

Future<void> playAudio(String base64Audio, String contentType) async {
  if (_inTest) return;
  stopAllPlayback();
  final player = _player ??= AudioPlayer();
  final done = Completer<void>();
  _playing = done;
  final sub = player.onPlayerComplete.listen((_) {
    if (!done.isCompleted) done.complete();
  });
  try {
    await player.play(BytesSource(base64Decode(base64Audio), mimeType: contentType));
    await done.future.timeout(const Duration(seconds: 60), onTimeout: () {});
  } catch (_) {
    if (!done.isCompleted) done.complete();
  } finally {
    await sub.cancel();
  }
}

void stopAllPlayback() {
  if (_inTest) return;
  unawaited(_player?.stop());
  unawaited(_ttsInstance?.stop());
  final playing = _playing;
  _playing = null;
  if (playing != null && !playing.isCompleted) playing.complete();
}

/// True when the app is in the background (the phone's "page hidden").
bool get pageHidden {
  if (_inTest) return false;
  final state = WidgetsBinding.instance.lifecycleState;
  return state != null && state != AppLifecycleState.resumed && state != AppLifecycleState.inactive;
}

Stream<bool> get pageVisibilityChanges {
  if (_inTest) return const Stream.empty();
  late StreamController<bool> controller;
  AppLifecycleListener? listener;
  controller = StreamController<bool>.broadcast(
    onListen: () {
      listener = AppLifecycleListener(
        onHide: () => controller.add(true),
        onShow: () => controller.add(false),
      );
    },
    onCancel: () => listener?.dispose(),
  );
  return controller.stream;
}
