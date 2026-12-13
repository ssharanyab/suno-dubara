import 'package:flutter/foundation.dart';

import '../../services/api_client.dart';
import '../../services/speech_service.dart';
import '../../services/voice_recorder.dart';
import 'voice_orb.dart';

/// One short voice exchange: speak a line, listen once, transcribe.
/// Used by Ask, Read my day and voice reminders. Never listens while speaking.
class VoiceSession extends ChangeNotifier {
  VoiceSession({required this.api, required this.speech, VoiceRecorder? recorder})
      : recorder = recorder ?? VoiceRecorder() {
    speech.speaking.addListener(notifyListeners);
    this.recorder.addListener(notifyListeners);
  }

  final ApiClient api;
  final SpeechService speech;
  final VoiceRecorder recorder;
  bool thinking = false;
  bool _disposed = false;

  VoicePhase get phase {
    if (speech.speaking.value) return VoicePhase.speaking;
    if (recorder.active && !recorder.paused) return VoicePhase.listening;
    if (thinking) return VoicePhase.thinking;
    return VoicePhase.idle;
  }

  double get level {
    final l = recorder.levels;
    if (l.length < 3) return 0;
    final tail = l.sublist(l.length - 3);
    return tail.reduce((a, b) => a + b) / 3;
  }

  Future<void> say(String text, String language) async {
    await recorder.stop(RecordingEnd.cancelled);
    await speech.speak(text, language);
  }

  /// Listens for one reply; returns the words, or null if nothing was heard.
  Future<String?> listen() async {
    speech.stop();
    if (!await recorder.requestPermission()) return null;
    final result = await recorder.record(VadRules.answer);
    if (result.end != RecordingEnd.finished) return null;
    thinking = true;
    _notify();
    try {
      final heard = await api.transcribe(result.wav!);
      return heard.transcript.isEmpty ? null : heard.transcript;
    } on ApiException {
      return null;
    } finally {
      thinking = false;
      _notify();
    }
  }

  /// Runs [work] while showing the Thinking state.
  Future<T> think<T>(Future<T> Function() work) async {
    thinking = true;
    _notify();
    try {
      return await work();
    } finally {
      thinking = false;
      _notify();
    }
  }

  /// Tap on the orb: stop speaking now, or finish listening.
  void tap() {
    if (speech.speaking.value) {
      speech.stop();
    } else if (recorder.active) {
      recorder.finishNow();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    speech.speaking.removeListener(notifyListeners);
    recorder.removeListener(notifyListeners);
    speech.stop();
    recorder.dispose();
    super.dispose();
  }
}
