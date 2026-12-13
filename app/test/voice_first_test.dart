import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suno_dobara/core/voice_pick.dart';
import 'package:suno_dobara/core/providers.dart';
import 'package:suno_dobara/core/theme.dart';
import 'package:suno_dobara/core/voice_lines.dart';
import 'package:suno_dobara/data/app_database.dart';
import 'package:suno_dobara/features/common/voice_orb.dart';
import 'package:suno_dobara/features/home/day_brief.dart';
import 'package:suno_dobara/features/voice/voice_flow.dart';
import 'package:suno_dobara/models/extraction.dart';
import 'package:suno_dobara/services/api_client.dart';
import 'package:suno_dobara/services/speech_service.dart';
import 'package:suno_dobara/services/voice_recorder.dart';

class _Api extends ApiClient {
  final answers = <String>[];

  @override
  Future<Extraction> extract(String transcript, {String? language}) async => const Extraction(
        context: 'A doctor visit.',
        emergency: false,
        items: [
          ActionItem(id: 'a', category: 'medical_test', status: ItemStatus.clear,
              displayText: 'Blood test on Monday', spokenText: 'Blood test on Monday', date: '2099-01-05'),
          ActionItem(id: 'b', category: 'payment', status: ItemStatus.clear,
              displayText: 'Pay 500 rupees', spokenText: 'Pay 500 rupees', amount: '500'),
        ],
      );

  @override
  Future<Extraction> answer({
    required String transcript,
    required Extraction extraction,
    required String itemId,
    required String answer,
  }) async {
    answers.add('$itemId=$answer');
    return extraction;
  }

  @override
  Future<TranscriptionResult> transcribe(Uint8List wav) async => const TranscriptionResult('', 'en', false);
}

class _Recorder extends VoiceRecorder {
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<RecordingResult> record(VadRules rules) async => const RecordingResult(RecordingEnd.failed);
  @override
  Future<void> stop(RecordingEnd reason) async {}
}

ActionWithConversation _row(int id, String text, {String? date, String status = 'clear'}) {
  final c = Conversation(
      id: 1, createdAt: DateTime(2026, 12, 12), state: 'saved', originalTranscript: '', transcript: '',
      language: 'hi', summary: '', emergency: false, sampleMode: false);
  final a = SavedAction(
      id: id, conversationId: 1, itemKey: '$id', category: 'other', status: status, displayText: text,
      spokenText: text, actionDate: date, done: false, timeConfirmed: false, remindToAsk: false);
  return ActionWithConversation(a, c);
}

class _SpeechApi extends ApiClient {
  _SpeechApi(this.fail);
  final bool Function() fail;
  final calls = <String>[];

  @override
  Future<SpeechAudio?> speech(String text, String language) async {
    calls.add(text);
    if (fail()) throw const ApiException('Spoken replies are paused for now.');
    return const SpeechAudio('UklGRg==', 'audio/wav');
  }
}

void main() {
  useWebFonts = false;
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('yes / no by voice', () {
    test('Hindi, Hinglish and English', () {
      expect(classifyYesNo('haan ji, sahi hai'), YesNo.yes);
      expect(classifyYesNo('हाँ'), YesNo.yes);
      expect(classifyYesNo('Yes, that is right'), YesNo.yes);
      expect(classifyYesNo('nahi, galat hai'), YesNo.no);
      expect(classifyYesNo('नहीं'), YesNo.no);
      expect(classifyYesNo('sahi nahi hai'), YesNo.no); // a "no" wins over "sahi"
      expect(classifyYesNo('Crocin 500'), YesNo.unclear);
    });
  });

  group('spoken lines', () {
    test('short, calm, in the reply language', () {
      expect(const VoiceLines('hi').previewHeadline(3, 2), 'मैंने आपके 3 काम लिख लिए हैं। बस 2 बातें आपसे पक्की करनी हैं।');
      expect(const VoiceLines('hi').teachBackItem(2, 'रात को एक गोली'), 'दूसरा काम: रात को एक गोली। क्या यह सही है?');
      expect(const VoiceLines('hi').teachBackItem(12, 'टेस्ट'), startsWith('12 नंबर का काम'));
      expect(const VoiceLines('en').previewHeadline(1, 0), 'You have 1 task. Everything is clear.');
      expect(const VoiceLines('hi').didNotCatch('?'), startsWith('माफ़ कीजिए'));
      for (final line in [
        const VoiceLines('en').teachBackIntro(3),
        const VoiceLines('en').teachBackWhatChange(),
        const VoiceLines('hi').teachBackDone(),
        const VoiceLines('hi').teachBackIntro(3),
        const VoiceLines('hi').teachBackIntro(1),
      ]) {
        expect(line.split(' ').length, lessThan(15), reason: line);
      }
    });

    test('reminder read-back says the day plainly', () {
      final now = DateTime.now();
      final tomorrow6pm = DateTime(now.year, now.month, now.day + 1, 18);
      expect(const VoiceLines('hi').reminderConfirm(tomorrow6pm), 'कल शाम 6 बजे याद दिलाऊँगी। ठीक है?');
      expect(const VoiceLines('en').reminderConfirm(tomorrow6pm), 'Tomorrow at 6:00 PM. Shall I remind you then?');
    });
  });

  group('read my day', () {
    final now = DateTime(2026, 12, 12, 9);
    final brief = DayBrief([
      _row(1, 'Pay electricity bill', date: '2026-12-10'),
      _row(2, 'Blood test', date: '2026-12-12'),
      _row(3, 'Collect report', date: '2026-12-13'),
      _row(4, 'Bring PAN card', date: '2026-12-20'),
      _row(5, 'Take the night tablet', status: 'unclear'),
    ], now: now);

    test('splits overdue, today, tomorrow, later and to confirm', () {
      expect(brief.now.map((a) => a.action.displayText), ['Pay electricity bill', 'Blood test']);
      expect(brief.tomorrow.single.action.displayText, 'Collect report');
      expect(brief.later.single.action.displayText, 'Bring PAN card');
      expect(brief.toConfirm.single.action.displayText, 'Take the night tablet');
    });

    test('one spoken briefing', () {
      expect(brief.spoken('en'),
          'Today you have 2 tasks. 1. Pay electricity bill. 2. Blood test. 1 task is overdue. '
          'Tomorrow, 1 task. Collect report. 1 thing still needs confirming.');
      expect(brief.spoken('hi'), 'आज आपके 2 काम हैं। पहला, Pay electricity bill। दूसरा, Blood test। '
          '1 काम की तारीख़ निकल चुकी है। और कल एक काम है। Collect report। 1 बात अभी पक्की करनी है।');
      expect(DayBrief(const [], now: now).spoken('en'), 'Nothing is planned for today or tomorrow.');
    });
  });

  group('teach-back', () {
    late AppDatabase db;
    late _Api api;
    late VoiceFlow flow;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      api = _Api();
      flow = VoiceFlow(api: api, db: db, speech: SpeechService(api), recorder: _Recorder(),
          prefs: () => const AppPrefs(voiceReplies: false));
    });
    tearDown(() async {
      flow.dispose();
      await db.close();
    });

    test('reads each action, yes moves on, the last yes finishes', () async {
      await flow.useTypedWords('Blood test on Monday and pay 500 rupees');
      expect(flow.stage, VoiceStage.preview);
      await flow.startTeachBack();
      expect(flow.stage, VoiceStage.teachBack);
      expect(flow.teachItem!.id, 'a');
      expect(flow.teachNote, isNotNull); // nothing heard: offers the buttons
      await flow.teachAnswer(true);
      expect(flow.teachItem!.id, 'b');
      await flow.teachAnswer(true);
      expect(flow.teachItem, isNull);
      expect(flow.teachFinished, isTrue);
    });

    test('stopping returns to the preview', () async {
      await flow.useTypedWords('Blood test on Monday');
      await flow.startTeachBack();
      await flow.stopTeachBack();
      expect(flow.stage, VoiceStage.preview);
      expect(flow.teachFinished, isFalse);
    });

    test('voice phase follows the work', () async {
      expect(flow.phase, VoicePhase.idle);
      flow.busy = true;
      expect(flow.phase, VoicePhase.thinking);
      flow.busy = false;
      flow.speech.speaking.value = true;
      expect(flow.phase, VoicePhase.speaking);
      flow.speech.speaking.value = false;
    });
  });

  test('questions speak their Hindi version when there is one', () {
    final q = ClarifyingQuestion.fromJson({
      'item_id': 'x', 'prompt': 'Which Monday?', 'source_phrase': 'next Monday',
      'spoken_prompt': 'कौन सा सोमवार?'
    });
    expect(q.spoken, 'कौन सा सोमवार?');
    expect(ClarifyingQuestion.fromJson({'item_id': 'x', 'prompt': 'When?', 'source_phrase': 'p'}).spoken, 'When?');
  });

  test('server speech is reused for repeated text and paused after a failure', () async {
    var failing = false;
    var now = DateTime(2026, 12, 13, 9);
    final api = _SpeechApi(() => failing);
    final speech = SpeechService(api, clock: () => now);

    speech.prefetch('Question one', 'hi');
    await speech.speak('Question one', 'hi');
    await speech.speak('Question one', 'hi');
    expect(api.calls, ['Question one']);

    failing = true;
    await speech.speak('Question two', 'hi');
    await speech.speak('Question two', 'hi');
    await speech.speak('Question three', 'hi');
    expect(api.calls, ['Question one', 'Question two'], reason: 'no retries during the cooldown');

    now = now.add(SpeechService.serverCooldown);
    failing = false;
    await speech.speak('Question three', 'hi');
    expect(api.calls.last, 'Question three');
    expect(speech.speaking.value, isFalse);
  });

  test('the most natural built-in voice wins when Gemini is unavailable', () {
    final local = voiceScore('Lekha', 'hi-IN', true, 'hi');
    final enhanced = voiceScore('Lekha (Enhanced)', 'hi-IN', true, 'hi');
    final google = voiceScore('Google हिन्दी', 'hi-IN', false, 'hi');
    final edge = voiceScore('Microsoft Swara Online (Natural) - Hindi (India)', 'hi-IN', false, 'hi');
    expect(enhanced, greaterThan(local));
    expect(google, greaterThan(local));
    expect(edge, greaterThan(local));
    expect(voiceScore('Samantha', 'en-US', true, 'hi'), -1);
    expect(voiceScore('Rishi', 'en-IN', true, 'en'), greaterThan(voiceScore('Samantha', 'en-US', true, 'en')));
  });
}
