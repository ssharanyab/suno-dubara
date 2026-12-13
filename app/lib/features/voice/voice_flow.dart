import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/providers.dart';
import '../../core/voice_lines.dart';
import '../../data/app_database.dart';
import '../../models/extraction.dart';
import '../../services/api_client.dart';
import '../../services/browser.dart' as browser;
import '../../services/reminders.dart';
import '../../services/speech_service.dart';
import '../../services/voice_recorder.dart';
import '../common/voice_orb.dart';

const sampleTranscript =
    'Doctor bola subah tablet khane ke baad leni hai, dusri raat ko. Blood test next Monday.';

enum VoiceStage {
  starting,
  permissionDenied,
  recording,
  processing,
  tryAgain,
  nothingActionable,
  question,
  preview,
  teachBack,
  error,
}

enum RecordMode { conversation, answer, correction }

/// Detects Hindi/Hinglish for typed text (recordings get the language from the backend).
String guessLanguage(String text) {
  if (RegExp(r'[ऀ-ॿ]').hasMatch(text)) return 'hi';
  final hinglish = RegExp(
      r'\b(hai|hain|bola|boli|subah|raat|khane|lena|leni|kal|parso|aur|nahi|kya|ko|ke|ki)\b',
      caseSensitive: false);
  return hinglish.allMatches(text).length >= 2 ? 'hi' : 'en';
}

/// State machine for record → transcribe → questions → preview → save.
class VoiceFlow extends ChangeNotifier {
  VoiceFlow({
    required this.api,
    required this.db,
    required this.speech,
    required this.recorder,
    required this.prefs,
  }) {
    _visibilitySub = browser.pageVisibilityChanges.listen(_onVisibility);
    speech.speaking.addListener(_notify);
  }

  final ApiClient api;
  final AppDatabase db;
  final SpeechService speech;
  final VoiceRecorder recorder;
  final AppPrefs Function() prefs;
  StreamSubscription<bool>? _visibilitySub;
  bool _disposed = false;

  VoiceStage stage = VoiceStage.starting;
  RecordMode mode = RecordMode.conversation;
  String message = '';
  Future<void> Function()? retry;

  Uint8List? lastWav;
  int? conversationId;
  String transcript = '';
  String originalTranscript = '';
  String? language; // from the first recording only
  Extraction? extraction;
  bool sampleMode = false;

  // Questions
  final List<String> _queue = [];
  final Set<String> _finishedQuestions = {};
  String? currentItemId;
  int questionNumber = 0;
  int get questionTotal => _queue.length.clamp(0, 5);
  int _reasks = 0;
  bool typingOffered = false;

  /// True when the typing screen is shown because the browser would not give us the microphone.
  bool micBlocked = false;
  static const micBlockedNote =
      'This browser is not letting the app use the microphone. You can type your answer instead.';
  bool micOpen = false;
  bool busy = false;
  String? questionNote;
  String? pendingAnswer;

  // Preview
  final List<Extraction> undoStack = [];
  String? correctingItemId;
  final StreamController<String> _flash = StreamController.broadcast();
  Stream<String> get flashes => _flash.stream;

  // Teach-back: read each action back and ask "Is this right?"
  int teachIndex = 0;
  bool teachBusy = false;
  bool teachFinished = false;
  String? teachNote;

  VoiceLines get lines => VoiceLines(replyLanguage);

  /// What the app is doing with sound, for the Listening / Thinking / Speaking display.
  VoicePhase get phase {
    if (speech.speaking.value) return VoicePhase.speaking;
    if (recorder.active && !recorder.paused) return VoicePhase.listening;
    if (stage == VoiceStage.processing || busy || teachBusy || correctingItemId != null) {
      return VoicePhase.thinking;
    }
    return VoicePhase.idle;
  }

  /// Tap on the orb while the app talks: stop talking at once. The flow then listens.
  void interrupt() => speech.stop();

  ClarifyingQuestion? get currentQuestion =>
      currentItemId == null ? null : extraction?.questionFor(currentItemId!);
  ActionItem? get currentItem =>
      currentItemId == null ? null : extraction?.item(currentItemId!);
  bool get hasSpeech =>
      transcript.isNotEmpty || (recorder.tracker?.heardSpeech ?? false);
  String get replyLanguage => language ?? 'en';

  void _set(VoiceStage s, [String msg = '']) {
    stage = s;
    message = msg;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  // ---------------- start ----------------

  Future<void> start({bool sample = false, int? resumeId}) async {
    if (resumeId != null) return _resume(resumeId);
    if (sample) {
      sampleMode = true;
      transcript = originalTranscript = sampleTranscript;
      language = 'hi';
      conversationId = await db.createDraft(
          transcript: transcript, language: 'hi', sampleMode: true);
      return runExtraction();
    }
    // Ask for the microphone first; then record straight away (no greeting, no beep).
    final allowed = await recorder.requestPermission();
    if (_disposed) return;
    if (!allowed) return _micUnavailable();
    return recordConversation();
  }

  Future<void> _resume(int id) async {
    final c = await db.conversation(id);
    if (c == null) return _set(VoiceStage.error, 'This draft is no longer available.');
    conversationId = id;
    transcript = c.transcript;
    originalTranscript = c.originalTranscript;
    language = c.language;
    sampleMode = c.sampleMode;
    if (c.extractionJson != null) {
      extraction = Extraction.fromJson(
          jsonDecode(c.extractionJson!) as Map<String, dynamic>);
      return goPreview(speak: false);
    }
    return runExtraction();
  }

  // ---------------- recording ----------------

  Future<void> recordConversation() async {
    speech.stop();
    mode = RecordMode.conversation;
    _set(VoiceStage.recording);
    final result = await recorder.record(VadRules.conversation);
    if (_disposed) return;
    switch (result.end) {
      case RecordingEnd.noSpeech:
        _set(VoiceStage.tryAgain,
            'We didn’t hear any words. Try again when you’re ready.');
      case RecordingEnd.unavailable:
        _micUnavailable();
      case RecordingEnd.failed:
        retry = recordConversation;
        _set(VoiceStage.error,
            'The microphone stopped unexpectedly. Check that no other app is using it.');
      case RecordingEnd.cancelled:
        break;
      case RecordingEnd.finished:
        lastWav = result.wav;
        await processAudio();
    }
  }

  Future<void> processAudio() async {
    final wav = lastWav;
    if (wav == null) return recordConversation();
    _set(VoiceStage.processing, 'Writing down what you said…');
    try {
      final result = await api.transcribe(wav);
      if (_disposed) return;
      if (result.transcript.isEmpty) {
        lastWav = null;
        return _set(VoiceStage.tryAgain,
            'We couldn’t make out the words clearly. Please say it once more, close to the phone.');
      }
      language ??= result.language;
      sampleMode = result.sampleMode;
      transcript = originalTranscript = result.transcript;
      conversationId = await db.createDraft(
          transcript: transcript, language: replyLanguage, sampleMode: sampleMode);
      lastWav = null; // the transcript is saved; temporary audio is no longer needed
      await runExtraction();
    } on ApiException catch (e) {
      retry = processAudio;
      _set(VoiceStage.error, '${e.message} Your recording is kept for retry.');
    }
  }

  void showTyping() {
    micBlocked = false;
    _set(VoiceStage.permissionDenied);
  }

  void _micUnavailable() {
    micBlocked = true;
    _set(VoiceStage.permissionDenied);
  }

  Future<void> useTypedWords(String text) async {
    final words = text.trim();
    if (words.isEmpty) return;
    transcript = originalTranscript = words;
    language ??= guessLanguage(words);
    conversationId = await db.createDraft(
        transcript: words, language: replyLanguage, sampleMode: false);
    await runExtraction();
  }

  Future<void> runExtraction() async {
    _set(VoiceStage.processing, 'Finding what matters…');
    try {
      final result = await api.extract(transcript, language: replyLanguage);
      if (_disposed) return;
      extraction = result;
      sampleMode = result.sampleMode;
      undoStack.clear();
      if (conversationId != null) {
        await db.updateDraft(conversationId!, transcript: transcript, extraction: result);
      }
      if (result.items.isEmpty) return _set(VoiceStage.nothingActionable);
      _queue
        ..clear()
        ..addAll(result.questions.map((q) => q.itemId).take(5));
      _finishedQuestions.clear();
      questionNumber = 0;
      await _nextQuestion();
    } on ApiException catch (e) {
      retry = runExtraction;
      _set(VoiceStage.error, '${e.message} Your words are saved as a draft.');
    }
  }

  /// Re-run extraction after the user edits the transcript (original words are kept).
  Future<void> updateTranscript(String edited) async {
    final text = edited.trim();
    if (text.isEmpty || text == transcript) return;
    await recorder.stop(RecordingEnd.cancelled);
    speech.stop();
    transcript = text;
    await runExtraction();
  }

  // ---------------- questions ----------------

  Future<void> _nextQuestion() async {
    final ext = extraction!;
    String? next;
    for (final id in _queue) {
      if (_finishedQuestions.contains(id)) continue;
      final item = ext.item(id);
      if (item == null || item.isClear || ext.questionFor(id) == null) {
        _finishedQuestions.add(id);
        continue;
      }
      next = id;
      break;
    }
    if (next == null) return goPreview();
    currentItemId = next;
    questionNumber = _queue.indexOf(next) + 1;
    _reasks = 0;
    typingOffered = false;
    questionNote = null;
    pendingAnswer = null;
    _set(VoiceStage.question);
    _prefetchFollowing(next);
    await _speakAndListen(currentQuestion!.spoken);
  }

  /// Fetch only the question after [current], so the server's small daily speech quota is
  /// not spent on questions the person may skip or that change after an answer.
  void _prefetchFollowing(String current) {
    if (!prefs().voiceReplies) return;
    final ext = extraction!;
    for (final id in _queue.skip(_queue.indexOf(current) + 1)) {
      if (_finishedQuestions.contains(id)) continue;
      final question = ext.questionFor(id);
      if (question == null || (ext.item(id)?.isClear ?? true)) continue;
      speech.prefetch(question.spoken, replyLanguage);
      return;
    }
  }

  Future<void> _speakAndListen(String text) async {
    final itemId = currentItemId;
    await recorder.stop(RecordingEnd.cancelled);
    if (prefs().voiceReplies) await speech.speak(text, replyLanguage);
    if (_disposed || stage != VoiceStage.question || currentItemId != itemId) return;
    if (browser.pageHidden) return;
    await listenForAnswer();
  }

  Future<void> listenForAnswer() async {
    if (stage != VoiceStage.question || busy) return;
    speech.stop();
    mode = RecordMode.answer;
    micOpen = true;
    questionNote = null;
    _notify();
    final itemId = currentItemId;
    final result = await recorder.record(VadRules.answer);
    micOpen = false;
    if (_disposed || currentItemId != itemId || stage != VoiceStage.question) return;
    switch (result.end) {
      case RecordingEnd.noSpeech:
        questionNote = 'Microphone closed. Tap “Answer by voice”, choose an option, or type.';
        _notify();
      case RecordingEnd.unavailable:
        typingOffered = true;
        questionNote = micBlockedNote;
        _notify();
      case RecordingEnd.failed:
        typingOffered = true;
        questionNote = 'The microphone stopped. You can type your answer instead.';
        _notify();
      case RecordingEnd.cancelled:
        _notify();
      case RecordingEnd.finished:
        busy = true;
        questionNote = 'Listening back…';
        _notify();
        try {
          final heard = await api.transcribe(result.wav!);
          busy = false;
          if (heard.transcript.isEmpty) return _unclearAnswer(typed: false);
          await submitAnswer(heard.transcript);
        } on ApiException catch (e) {
          busy = false;
          typingOffered = true;
          questionNote = '${e.message} You can also type your answer.';
          _notify();
        }
    }
  }

  Future<void> submitAnswer(String answer, {bool typed = false}) async {
    final ext = extraction;
    final itemId = currentItemId;
    if (ext == null || itemId == null || answer.trim().isEmpty) return;
    await recorder.stop(RecordingEnd.cancelled);
    speech.stop();
    busy = true;
    pendingAnswer = answer;
    questionNote = 'Checking your answer…';
    _notify();
    try {
      final updated = await api.answer(
          transcript: transcript, extraction: ext, itemId: itemId, answer: answer);
      if (_disposed) return;
      busy = false;
      pendingAnswer = null;
      extraction = updated;
      if (conversationId != null) {
        await db.updateDraft(conversationId!, extraction: updated);
      }
      if (updated.item(itemId)?.isClear ?? true) {
        _finishedQuestions.add(itemId);
        return _nextQuestion();
      }
      return _unclearAnswer(typed: typed);
    } on ApiException catch (e) {
      busy = false;
      questionNote = e.message;
      _notify();
    }
  }

  Future<void> retryPendingAnswer() async {
    final a = pendingAnswer;
    if (a != null) await submitAnswer(a, typed: typingOffered);
  }

  Future<void> _unclearAnswer({required bool typed}) async {
    if (typed || typingOffered && _reasks > 0) {
      // Typed answers that still don't resolve it: keep the item unresolved and move on.
      _finishedQuestions.add(currentItemId!);
      return _nextQuestion();
    }
    if (_reasks == 0) {
      _reasks = 1;
      questionNote = 'Sorry, that wasn’t clear to us. Asking once more.';
      _notify();
      return _speakAndListen(lines.didNotCatch(currentQuestion!.spoken));
    }
    typingOffered = true;
    questionNote = 'Please type the answer below, or choose “I don’t know”.';
    _notify();
  }

  Future<void> dontKnow() async {
    await recorder.stop(RecordingEnd.cancelled);
    speech.stop();
    if (currentItemId != null) _finishedQuestions.add(currentItemId!);
    await _nextQuestion();
  }

  Future<void> skipToSummary() async {
    await recorder.stop(RecordingEnd.cancelled);
    speech.stop();
    await goPreview();
  }

  // ---------------- preview ----------------

  Future<void> goPreview({bool speak = true}) async {
    currentItemId = null;
    _set(VoiceStage.preview);
    final ext = extraction;
    if (!speak || ext == null || !prefs().voiceReplies) return;
    await speech.speak(lines.previewHeadline(ext.items.length, ext.unresolvedCount), replyLanguage);
    // Voice-first: go straight on to reading each action back, unless the user moved on.
    if (!_disposed && stage == VoiceStage.preview && ext.items.isNotEmpty) await startTeachBack();
  }

  // ---------------- teach-back ----------------

  Future<void> _say(String text) async {
    await recorder.stop(RecordingEnd.cancelled);
    if (prefs().voiceReplies) await speech.speak(text, replyLanguage);
  }

  Future<void> startTeachBack() async {
    final ext = extraction;
    if (ext == null || ext.items.isEmpty) return;
    teachIndex = 0;
    teachFinished = false;
    teachNote = null;
    _set(VoiceStage.teachBack);
    await _say(lines.teachBackIntro(ext.items.length));
    await _teachItem();
  }

  ActionItem? get teachItem {
    final items = extraction?.items ?? const <ActionItem>[];
    return teachIndex < items.length ? items[teachIndex] : null;
  }

  Future<void> _teachItem({bool again = false}) async {
    final item = teachItem;
    if (item == null) return _teachFinish();
    final at = teachIndex;
    teachNote = null;
    _notify();
    await _say(again ? lines.teachBackYesNo() : lines.teachBackItem(at + 1, item.spokenText));
    if (_disposed || stage != VoiceStage.teachBack || teachIndex != at) return;
    final heard = await _listenOnce();
    if (_disposed || stage != VoiceStage.teachBack || teachIndex != at) return;
    if (heard == null) {
      teachNote = lines.hi ? 'हाँ या नहीं दबाइए, या गोले को छूकर बोलिए।' : 'Tap Yes or No, or tap the circle to answer.';
      return _notify();
    }
    switch (classifyYesNo(heard)) {
      case YesNo.yes:
        return teachAnswer(true);
      case YesNo.no:
        return teachAnswer(false);
      case YesNo.unclear:
        if (!again) return _teachItem(again: true);
        teachNote = lines.hi ? 'हाँ या नहीं दबाइए।' : 'Tap Yes or No.';
        _notify();
    }
  }

  /// Tap on the orb in teach-back: listen for yes or no again.
  Future<void> teachListenAgain() => _teachItem(again: true);

  Future<void> teachAnswer(bool yes) async {
    await recorder.stop(RecordingEnd.cancelled);
    speech.stop();
    if (yes) {
      teachIndex++;
      return _teachItem();
    }
    return _teachCorrection();
  }

  Future<void> _teachCorrection() async {
    final item = teachItem;
    if (item == null) return;
    final at = teachIndex;
    await _say(lines.teachBackWhatChange());
    if (_disposed || stage != VoiceStage.teachBack || teachIndex != at) return;
    final heard = await _listenOnce();
    if (_disposed || stage != VoiceStage.teachBack || teachIndex != at) return;
    if (heard == null) {
      teachNote = lines.hi ? 'बदलने के लिए “Edit” दबाइए।' : 'Tap Edit to change it by typing.';
      return _notify();
    }
    final ext = extraction!;
    teachBusy = true;
    _notify();
    try {
      final updated = await api.answer(transcript: transcript, extraction: ext, itemId: item.id, answer: heard);
      undoStack.add(ext);
      extraction = updated;
      if (conversationId != null) await db.updateDraft(conversationId!, extraction: updated);
      teachBusy = false;
      _notify();
      await _say(lines.teachBackUpdated(updated.item(item.id)?.spokenText ?? item.spokenText));
      if (_disposed || stage != VoiceStage.teachBack || teachIndex != at) return;
      teachIndex++;
      return _teachItem();
    } on ApiException catch (e) {
      teachBusy = false;
      teachNote = e.message;
      _notify();
    }
  }

  Future<String?> _listenOnce() async {
    mode = RecordMode.answer;
    _notify();
    final result = await recorder.record(VadRules.answer);
    if (result.end != RecordingEnd.finished) return null;
    teachBusy = true;
    _notify();
    try {
      final text = (await api.transcribe(result.wav!)).transcript;
      return text.isEmpty ? null : text;
    } on ApiException {
      return null;
    } finally {
      teachBusy = false;
      _notify();
    }
  }

  Future<void> _teachFinish() async {
    await _say(lines.teachBackDone());
    if (_disposed || stage != VoiceStage.teachBack) return;
    teachFinished = true;
    _notify();
  }

  /// Leave teach-back and show the plain preview.
  Future<void> stopTeachBack() async {
    await recorder.stop(RecordingEnd.cancelled);
    speech.stop();
    _set(VoiceStage.preview);
  }

  Future<void> listen(ActionItem item) async {
    await recorder.stop(RecordingEnd.cancelled);
    await speech.speak(item.spokenText, replyLanguage);
  }

  /// Edit sheet: apply several field changes to one item as a single undoable step.
  Future<void> correctFields(ActionItem item, Map<String, String?> changes) async {
    var ext = extraction;
    if (ext == null || changes.isEmpty) return;
    Extraction? firstUndo;
    try {
      for (final entry in changes.entries) {
        final (updated, undo) = await api.correct(
            extraction: ext!, itemId: item.id, field: entry.key, value: entry.value);
        firstUndo ??= undo;
        ext = updated;
      }
    } on ApiException catch (e) {
      _flash.add(e.message);
    }
    if (firstUndo == null) return;
    undoStack.add(firstUndo);
    extraction = ext;
    if (conversationId != null) await db.updateDraft(conversationId!, extraction: ext);
    _flash.add('Updated. You can undo this.');
    _notify();
  }

  /// Mic on a card: say the correction for that one item.
  Future<void> correctByVoice(ActionItem item) async {
    final ext = extraction;
    if (ext == null) return;
    speech.stop();
    correctingItemId = item.id;
    mode = RecordMode.correction;
    _notify();
    final result = await recorder.record(VadRules.answer);
    if (_disposed) return;
    if (result.end != RecordingEnd.finished) {
      correctingItemId = null;
      if (result.end == RecordingEnd.noSpeech) _flash.add('No correction heard. Try again or tap Edit.');
      return _notify();
    }
    try {
      final heard = await api.transcribe(result.wav!);
      if (heard.transcript.isEmpty) {
        _flash.add('We couldn’t make out the correction. Please try again or tap Edit.');
      } else {
        final updated = await api.answer(
            transcript: transcript, extraction: ext, itemId: item.id, answer: heard.transcript);
        undoStack.add(ext);
        extraction = updated;
        if (conversationId != null) await db.updateDraft(conversationId!, extraction: updated);
        _flash.add('Correction applied: “${heard.transcript}”. You can undo this.');
      }
    } on ApiException catch (e) {
      _flash.add(e.message);
    }
    correctingItemId = null;
    _notify();
  }

  Future<void> undo() async {
    if (undoStack.isEmpty) return;
    extraction = undoStack.removeLast();
    if (conversationId != null) await db.updateDraft(conversationId!, extraction: extraction);
    _flash.add('Last correction undone.');
    _notify();
  }

  /// Confirm & Save. Returns the saved conversation id.
  Future<int?> confirmAndSave({bool asNote = false}) async {
    await recorder.stop(RecordingEnd.cancelled);
    speech.stop();
    final ext = extraction ??
        Extraction(context: transcript, emergency: false, items: const [], sampleMode: sampleMode);
    conversationId ??= await db.createDraft(
        transcript: transcript, language: replyLanguage, sampleMode: sampleMode);
    final p = prefs();
    await db.saveConversation(
      conversationId: conversationId!,
      extraction: ext.context.isEmpty && asNote
          ? Extraction(context: 'Note', emergency: ext.emergency, items: ext.items, sampleMode: ext.sampleMode)
          : ext,
      transcript: transcript,
      asNote: asNote,
      remindersFor: (item) => (item.isClear && !item.isMedicine)
          ? defaultReminders(date: item.date, dayBefore: p.dayBefore, sameDay: p.sameDay)
          : const [],
    );
    return conversationId;
  }

  /// Record Again: forget this attempt (draft removed) but keep the reply language.
  Future<void> recordAgain() async {
    if (conversationId != null) await db.deleteConversation(conversationId!);
    conversationId = null;
    transcript = originalTranscript = '';
    extraction = null;
    lastWav = null;
    final allowed = await recorder.requestPermission();
    if (!allowed) return _micUnavailable();
    await recordConversation();
  }

  Future<void> discardDraft() async {
    await recorder.stop(RecordingEnd.cancelled);
    speech.stop();
    if (conversationId != null) await db.deleteConversation(conversationId!);
    conversationId = null;
  }

  Future<void> stopEverything() async {
    await recorder.stop(RecordingEnd.cancelled);
    speech.stop();
  }

  // Never listen while the page is hidden.
  void _onVisibility(bool hidden) {
    if (!hidden) return;
    speech.stop();
    if (!recorder.active) return;
    if (mode == RecordMode.conversation) {
      recorder.pause();
    } else {
      recorder.stop(RecordingEnd.cancelled);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    speech.speaking.removeListener(_notify);
    _visibilitySub?.cancel();
    speech.stop();
    _flash.close();
    super.dispose();
  }
}
