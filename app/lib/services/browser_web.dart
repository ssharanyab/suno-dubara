import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

web.HTMLAudioElement? _audio;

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

Future<web.SpeechSynthesisVoice?> _voiceFor(String lang) async {
  final voices = await _voices();
  final prefix = lang == 'hi' ? 'hi' : 'en';
  web.SpeechSynthesisVoice? best;
  for (final v in voices) {
    final l = v.lang.toLowerCase();
    if (!l.startsWith(prefix)) continue;
    if (prefix == 'en' && l == 'en-in') return v;
    if (prefix == 'hi' && l == 'hi-in') return v;
    best ??= v;
  }
  return best;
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
    ..rate = 0.9;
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
