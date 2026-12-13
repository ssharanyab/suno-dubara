import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../core/voice_pick.dart';

web.HTMLAudioElement? _audio;
Completer<void>? _playing; // released by stopAllPlayback so callers never hang

Future<List<web.SpeechSynthesisVoice>> _voices() async {
  final synth = web.window.speechSynthesis;
  var voices = synth.getVoices().toDart;
  if (voices.isNotEmpty) return voices;
  // Chrome loads voices asynchronously.
  final completer = Completer<void>();
  synth.onvoiceschanged = ((web.Event _) {
    if (!completer.isCompleted) completer.complete();
  }).toJS;
  await completer.future
      .timeout(const Duration(milliseconds: 1500), onTimeout: () {});
  voices = synth.getVoices().toDart;
  return voices;
}

/// Picks the most natural-sounding built-in voice, used only when the Gemini voice is unavailable.
/// Neural / online voices ("Google हिन्दी", "Microsoft Swara Online (Natural)", "Lekha (Enhanced)")
/// sound far less robotic than the basic local ones.
Future<web.SpeechSynthesisVoice?> _voiceFor(String lang) async {
  final voices = await _voices();
  final prefix = lang == 'hi' ? 'hi' : 'en';
  web.SpeechSynthesisVoice? best;
  var bestScore = -1;
  for (final v in voices) {
    final score = voiceScore(v.name, v.lang, v.localService, prefix);
    if (score > bestScore) {
      best = v;
      bestScore = score;
    }
  }
  return bestScore < 0 ? null : best;
}

Future<bool> hasVoiceFor(String lang) async => (await _voiceFor(lang)) != null;

Future<void> speakWithBrowser(String text, String lang) async {
  final voice = await _voiceFor(lang);
  if (voice == null) return;
  final synth = web.window.speechSynthesis;
  synth.cancel();
  final utterance = web.SpeechSynthesisUtterance(text)
    ..voice = voice
    ..lang = voice.lang
    ..rate = 0.95
    ..pitch = 1.0;
  final done = Completer<void>();
  void finish() {
    if (!done.isCompleted) done.complete();
  }

  utterance.onend = ((web.Event _) => finish()).toJS;
  utterance.onerror = ((web.Event _) => finish()).toJS;
  synth.speak(utterance);
  // Safety net: some browsers never fire `end`.
  final words = text.split(RegExp(r'\s+')).length;
  await done.future.timeout(Duration(seconds: 4 + words), onTimeout: () {
    synth.cancel();
  });
}

Future<void> playAudio(String base64, String contentType) async {
  stopAllPlayback();
  final audio = web.HTMLAudioElement()..src = 'data:$contentType;base64,$base64';
  _audio = audio;
  final done = Completer<void>();
  _playing = done;
  void finish() {
    if (!done.isCompleted) done.complete();
  }

  audio.onended = ((web.Event _) => finish()).toJS;
  audio.onerror = ((web.Event _) => finish()).toJS;
  try {
    await audio.play().toDart;
  } catch (_) {
    finish();
  }
  await done.future.timeout(const Duration(seconds: 60), onTimeout: () {});
  if (identical(_audio, audio)) _audio = null;
}

void stopAllPlayback() {
  web.window.speechSynthesis.cancel();
  _audio?.pause();
  _audio = null;
  final playing = _playing;
  _playing = null;
  if (playing != null && !playing.isCompleted) playing.complete();
}

bool get pageHidden => web.document.hidden;

Stream<bool> get pageVisibilityChanges {
  late StreamController<bool> controller;
  JSFunction? listener;
  controller = StreamController<bool>.broadcast(
    onListen: () {
      listener = ((web.Event _) => controller.add(web.document.hidden)).toJS;
      web.document.addEventListener('visibilitychange', listener);
    },
    onCancel: () {
      if (listener != null) {
        web.document.removeEventListener('visibilitychange', listener);
      }
    },
  );
  return controller.stream;
}
