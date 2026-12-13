import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

/// How the recorder decides it is finished.
class VadRules {
  const VadRules({
    required this.noSpeechTimeout,
    required this.countdownAfter,
    required this.finishAfter,
    this.maxDuration = const Duration(minutes: 2),
  });

  /// Main recording: 8 s with no speech discards; countdown after 2 s quiet; finish at 5 s.
  static const conversation = VadRules(
    noSpeechTimeout: Duration(seconds: 8),
    countdownAfter: Duration(seconds: 2),
    finishAfter: Duration(seconds: 5),
  );

  /// Answers / corrections: finish after 3 s quiet; close after 8 s with no speech.
  static const answer = VadRules(
    noSpeechTimeout: Duration(seconds: 8),
    countdownAfter: Duration(seconds: 3),
    finishAfter: Duration(seconds: 3),
  );

  final Duration noSpeechTimeout;
  final Duration countdownAfter;
  final Duration finishAfter;
  final Duration maxDuration;
}

/// [unavailable]: the microphone never started (blocked by the browser, no device, or in use).
/// [failed]: it started, then stopped with an error.
enum RecordingEnd { finished, noSpeech, cancelled, failed, unavailable }

class RecordingResult {
  const RecordingResult(this.end, [this.wav]);
  final RecordingEnd end;
  final Uint8List? wav;
}

/// Pure voice-activity state machine, separated from the microphone so it can be unit-tested.
class VadTracker {
  VadTracker(this.rules);

  final VadRules rules;
  Duration elapsed = Duration.zero;
  Duration? lastSpeechAt;
  double noiseFloor = -60;

  /// How far above the background a sound must be to count as speech. 9 dB, not 12: in a loud room
  /// a voice held at arm's length was missed.
  static const speechMargin = 9.0;
  int _samples = 0;

  /// The speaker's own loudness (recent peak while talking). In a noisy room, chatter can sit more
  /// than 12 dB above the floor all the time; once a voice is heard, "quiet" means clearly quieter
  /// than that voice, so the recording still finishes when the person stops.
  double? speechPeak;
  static const _belowVoice = 15.0; // dB under the speaker's peak that counts as quiet
  static const _peakDecayPerSecond = 1.0; // let the peak follow a speaker who moves away

  bool get heardSpeech => lastSpeechAt != null;

  Duration get quiet =>
      lastSpeechAt == null ? elapsed : elapsed - lastSpeechAt!;

  /// Feed one amplitude sample (dBFS) taken after [step]; returns an end reason or null.
  RecordingEnd? add(double dbfs, Duration step) {
    elapsed += step;
    final level = (dbfs.isFinite ? dbfs : -160.0).clamp(-90.0, 0.0);
    // Adaptive threshold: speech must be clearly above the room's background noise.
    // The floor drops quickly to quiet moments and rises slowly with steady noise.
    _samples++;
    if (_samples <= 3) {
      noiseFloor = _samples == 1 ? level : math.min(noiseFloor, level);
    } else if (level < noiseFloor) {
      noiseFloor = level;
    } else if (level < noiseFloor + 12) {
      // Only non-speech samples move the floor up, so long continuous speech is never
      // absorbed into "background noise".
      noiseFloor += (level - noiseFloor) * 0.05;
    }
    var threshold = math.max(-50.0, noiseFloor + speechMargin);
    final peak = speechPeak;
    if (peak != null) threshold = math.max(threshold, peak - _belowVoice);
    if (level > threshold) {
      lastSpeechAt = elapsed;
      // Adjusts only while the person talks, so quiet never drifts back into "speech".
      final decayed = (peak ?? level) - _peakDecayPerSecond * step.inMilliseconds / 1000;
      speechPeak = math.max(decayed, level);
    }
    if (!heardSpeech && elapsed >= rules.noSpeechTimeout) return RecordingEnd.noSpeech;
    if (heardSpeech && quiet >= rules.finishAfter) return RecordingEnd.finished;
    if (elapsed >= rules.maxDuration) return RecordingEnd.finished;
    return null;
  }

  /// Seconds left in the visible countdown, or null when no countdown is shown.
  int? get countdown {
    if (!heardSpeech || quiet < rules.countdownAfter) return null;
    if (rules.finishAfter <= rules.countdownAfter) return null;
    final left = rules.finishAfter - quiet;
    return (left.inMilliseconds / 1000).ceil().clamp(1, 9);
  }
}

/// Records 16 kHz mono PCM from the browser microphone and wraps it as WAV.
class VoiceRecorder extends ChangeNotifier {
  VoiceRecorder({AudioRecorder? recorder}) : _recorder = recorder ?? AudioRecorder();

  static const _step = Duration(milliseconds: 100);
  final AudioRecorder _recorder;
  final _pcm = BytesBuilder(copy: false);
  final List<double> levels = List.filled(32, 0, growable: true);
  StreamSubscription<Uint8List>? _audioSub;
  Completer<RecordingResult>? _done;
  VadTracker? tracker;
  double _lastDb = -160;
  Timer? _timer;
  bool paused = false;
  bool _finishing = false;
  bool get active => _done != null && !_done!.isCompleted && !_finishing;

  Future<bool> requestPermission() async {
    try {
      // Some browsers leave the permission prompt pending; treat a long wait as "not allowed".
      return await _recorder.hasPermission().timeout(const Duration(seconds: 15));
    } catch (_) {
      return false;
    }
  }

  /// Starts recording; the future completes when VAD, Done, Cancel or an error ends it.
  Future<RecordingResult> record(VadRules rules) async {
    await stop(RecordingEnd.cancelled);
    _pcm.clear();
    paused = false;
    tracker = VadTracker(rules);
    _done = Completer<RecordingResult>();
    final done = _done!;
    // Phones (unlike browsers) never ask by themselves: every path into recording, such as
    // answering a question after "Try this example", must ask for the microphone first.
    if (!kIsWeb && !await requestPermission()) {
      unawaited(_finish(RecordingEnd.unavailable));
      return done.future;
    }
    try {
      final stream = await _recorder.startStream(const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
        echoCancel: true,
        noiseSuppress: true,
        autoGain: true,
      )).timeout(const Duration(seconds: 8));
      if (done.isCompleted || !identical(done, _done)) {
        // Cancelled while the browser was still starting the microphone.
        unawaited(_safeStop());
        return done.future;
      }
      // Loudness is measured from the samples themselves: the plugin's amplitude stream can
      // only be listened to once per recorder, which broke every second recording.
      _audioSub = stream.listen((bytes) {
        _pcm.add(bytes);
        _lastDb = pcm16Dbfs(bytes);
      }, onError: (_) => _finish(RecordingEnd.failed));
      _timer = Timer.periodic(_step, (_) => _tick());
    } catch (error) {
      debugPrint('Microphone could not start: ${error.runtimeType}: $error');
      _finish(RecordingEnd.unavailable);
    }
    notifyListeners();
    return done.future;
  }

  void _tick() {
    final t = tracker;
    if (t == null || paused || !active) return;
    final end = t.add(_lastDb, _step);
    final normalized = ((_lastDb + 60) / 60).clamp(0.04, 1.0).toDouble();
    levels
      ..removeAt(0)
      ..add(normalized);
    notifyListeners();
    if (end != null) _finish(end);
  }

  Future<void> pause() async {
    if (!active || paused) return;
    paused = true;
    try {
      await _recorder.pause();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> resume() async {
    if (!active || !paused) return;
    paused = false;
    try {
      await _recorder.resume();
    } catch (_) {}
    notifyListeners();
  }

  /// Done button: the person says they spoke, so send what was captured (at least one second).
  /// In a loud room speech may never stand out from the noise; the server still checks the words
  /// and says so if there were none.
  Future<void> finishNow() => _finish(
      (tracker?.heardSpeech ?? false) || (tracker?.elapsed ?? Duration.zero) >= const Duration(seconds: 1)
          ? RecordingEnd.finished
          : RecordingEnd.noSpeech);

  Future<void> stop(RecordingEnd reason) async {
    if (active) await _finish(reason);
  }

  Future<void> _finish(RecordingEnd end) async {
    final done = _done;
    if (done == null || done.isCompleted || _finishing) return;
    _finishing = true;
    _timer?.cancel();
    final audioSub = _audioSub;
    _audioSub = null;
    // Stop the microphone, but never let a stuck browser call block the flow.
    await _safeStop();
    await audioSub?.cancel();
    final pcm = _pcm.takeBytes();
    paused = false;
    if (end == RecordingEnd.finished && pcm.isNotEmpty) {
      done.complete(RecordingResult(end, wavFromPcm16(pcm)));
    } else {
      done.complete(RecordingResult(
          end == RecordingEnd.finished ? RecordingEnd.noSpeech : end));
    }
    _finishing = false;
    for (var i = 0; i < levels.length; i++) {
      levels[i] = 0;
    }
    notifyListeners();
  }

  Future<void> _safeStop() async {
    try {
      await _recorder.stop().timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_finish(RecordingEnd.cancelled));
    unawaited(_recorder.dispose());
    super.dispose();
  }
}

/// Loudness of a chunk of 16-bit little-endian PCM, in dBFS (-160 for silence).
double pcm16Dbfs(Uint8List bytes) {
  final samples = bytes.length ~/ 2;
  if (samples == 0) return -160;
  final data = ByteData.sublistView(bytes);
  var sum = 0.0;
  for (var i = 0; i < samples; i++) {
    final v = data.getInt16(i * 2, Endian.little) / 32768.0;
    sum += v * v;
  }
  final rms = math.sqrt(sum / samples);
  return rms <= 0 ? -160 : 20 * math.log(rms) / math.ln10;
}

Uint8List wavFromPcm16(Uint8List pcm, {int sampleRate = 16000}) {
  final header = ByteData(44);
  void tag(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      header.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  header.setUint32(4, 36 + pcm.length, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little); // PCM
  header.setUint16(22, 1, Endian.little); // mono
  header.setUint32(24, sampleRate, Endian.little);
  header.setUint32(28, sampleRate * 2, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  header.setUint32(40, pcm.length, Endian.little);
  return (BytesBuilder()
        ..add(header.buffer.asUint8List())
        ..add(pcm))
      .toBytes();
}
