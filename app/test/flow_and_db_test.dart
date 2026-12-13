import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suno_dobara/core/providers.dart';
import 'package:suno_dobara/core/theme.dart';
import 'package:suno_dobara/data/app_database.dart';
import 'package:suno_dobara/features/common/first_use_notice.dart';
import 'package:suno_dobara/features/home/home_page.dart';
import 'package:suno_dobara/features/voice/voice_flow.dart';
import 'package:suno_dobara/main.dart';
import 'package:suno_dobara/models/extraction.dart';
import 'package:suno_dobara/services/api_client.dart';
import 'package:suno_dobara/services/speech_service.dart';
import 'package:suno_dobara/services/voice_recorder.dart';

Extraction _sample({String? bloodDate, ItemStatus bloodStatus = ItemStatus.unclear}) => Extraction(
      context: 'A doctor visit, two tablets, and a blood test.',
      emergency: false,
      items: [
        const ActionItem(
            id: 'morning-tablet',
            category: 'medicine',
            status: ItemStatus.unclear,
            sourcePhrase: 'subah tablet khane ke baad',
            displayText: 'Take the first tablet after breakfast.',
            spokenText: 'Take the first tablet after breakfast.'),
        ActionItem(
            id: 'blood-test',
            category: 'deadline',
            status: bloodStatus,
            sourcePhrase: 'Blood test next Monday',
            displayText: 'Get a blood test.',
            spokenText: 'Get a blood test.',
            date: bloodDate),
      ],
      questions: const [
        ClarifyingQuestion(
            itemId: 'morning-tablet', prompt: 'What is the tablet called?', sourcePhrase: 'subah tablet'),
        ClarifyingQuestion(
            itemId: 'blood-test',
            prompt: 'Which Monday did they mean?',
            sourcePhrase: 'Blood test next Monday',
            choices: ['Monday, 30 November 2026', 'Monday, 7 December 2026']),
      ],
    );

class FakeApi extends ApiClient {
  final answers = <String>[];
  bool failExtract = false;

  @override
  Future<Extraction> extract(String transcript, {String? language}) async {
    if (failExtract) throw const ApiException('Conversation analysis failed; retry.');
    return _sample();
  }

  @override
  Future<Extraction> answer({
    required String transcript,
    required Extraction extraction,
    required String itemId,
    required String answer,
  }) async {
    answers.add('$itemId=$answer');
    if (itemId == 'blood-test' && answer.contains('7 December')) {
      return _sample(bloodDate: '2099-12-07', bloodStatus: ItemStatus.clear);
    }
    return _sample(); // unresolved
  }

  @override
  Future<TranscriptionResult> transcribe(Uint8List wav) async =>
      const TranscriptionResult('', 'en', false);
}

class _BlockedMicRecorder extends VoiceRecorder {
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<RecordingResult> record(VadRules rules) async => const RecordingResult(RecordingEnd.unavailable);
  @override
  Future<void> stop(RecordingEnd reason) async {}
}

class FakeRecorder extends VoiceRecorder {
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<RecordingResult> record(VadRules rules) async => const RecordingResult(RecordingEnd.failed);
  @override
  Future<void> stop(RecordingEnd reason) async {}
}

void main() {
  useWebFonts = false; // no network in tests
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('database', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('migrates saved conversations and actions from schema version 2', () async {
      final migrated = AppDatabase(NativeDatabase.memory(setup: (database) {
        database.execute('''
          CREATE TABLE saved_conversations (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            transcript TEXT NOT NULL,
            summary TEXT NOT NULL,
            language TEXT NOT NULL,
            sample_mode INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL
          )
        ''');
        database.execute('''
          CREATE TABLE saved_action_items (
            id TEXT NOT NULL PRIMARY KEY,
            conversation_id INTEGER NOT NULL REFERENCES saved_conversations(id) ON DELETE CASCADE,
            category TEXT NOT NULL,
            display_text TEXT NOT NULL,
            spoken_text TEXT NOT NULL DEFAULT '',
            status TEXT NOT NULL,
            source_phrase TEXT,
            action_date TEXT,
            action_time TEXT,
            amount TEXT,
            risk TEXT
          )
        ''');
        database.execute('''
          INSERT INTO saved_conversations
            (id, transcript, summary, language, sample_mode, created_at)
          VALUES (7, 'Doctor bola subah tablet', 'Take a tablet after breakfast.', 'hi', 0, 0)
        ''');
        database.execute('''
          INSERT INTO saved_action_items
            (id, conversation_id, category, display_text, spoken_text, status, source_phrase)
          VALUES ('morning-tablet', 7, 'medicine', 'Take a tablet after breakfast.',
                  'Take the tablet after breakfast.', 'unclear', 'subah tablet')
        ''');
        database.execute('PRAGMA user_version = 2');
      }));
      addTearDown(migrated.close);

      final conversations = await migrated.watchConversations().first;
      expect(conversations.single.id, 7);
      expect(conversations.single.state, 'saved');
      expect(conversations.single.originalTranscript, 'Doctor bola subah tablet');
      expect(conversations.single.transcript, 'Doctor bola subah tablet');

      final actions = await migrated.watchActionsFor(7).first;
      expect(actions.single.itemKey, 'morning-tablet');
      expect(actions.single.spokenText, 'Take the tablet after breakfast.');
      expect(actions.single.sourcePhrase, 'subah tablet');
    });

    test('saved conversation, upcoming order (overdue first), reminders, delete all', () async {
      final id = await db.createDraft(transcript: 'x', language: 'en', sampleMode: false);
      final ext = Extraction(context: 'c', emergency: false, items: const [
        ActionItem(id: 'a', category: 'deadline', status: ItemStatus.clear, displayText: 'Later',
            spokenText: 'Later', date: '2099-01-02'),
        ActionItem(id: 'b', category: 'deadline', status: ItemStatus.clear, displayText: 'Overdue',
            spokenText: 'Overdue', date: '2000-01-01'),
        ActionItem(id: 'c', category: 'note', status: ItemStatus.unclear, displayText: 'Undated',
            spokenText: 'Undated'),
      ]);
      await db.saveConversation(
        conversationId: id,
        extraction: ext,
        transcript: 'x',
        asNote: false,
        remindersFor: (i) => i.id == 'a' ? [DateTime(2000, 1, 1)] : const [],
      );
      final upcoming = await db.watchUpcoming().first;
      expect(upcoming.map((u) => u.action.displayText), ['Overdue', 'Later', 'Undated']);
      final due = await db.dueReminders(DateTime.now());
      expect(due.single.action.displayText, 'Later');
      await db.markFired(due.single.reminder.id);
      expect(await db.dueReminders(DateTime.now()), isEmpty);

      await db.deleteAll();
      expect(await db.watchConversations().first, isEmpty);
      expect(await db.watchUpcoming().first, isEmpty);
    });

    test('drafts are excluded from upcoming actions', () async {
      await db.createDraft(transcript: 'x', language: 'en', sampleMode: false);
      expect((await db.watchConversations().first).single.state, 'draft');
      expect(await db.watchUpcoming().first, isEmpty);
    });
  });

  group('voice flow', () {
    late AppDatabase db;
    late FakeApi api;
    late VoiceFlow flow;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      api = FakeApi();
      flow = VoiceFlow(
        api: api,
        db: db,
        speech: SpeechService(api),
        recorder: FakeRecorder(),
        prefs: () => const AppPrefs(voiceReplies: false),
      );
    });
    tearDown(() async {
      flow.dispose();
      await db.close();
    });

    test('sample: questions one at a time, I don\'t know is not repeated, choice resolves, save', () async {
      await flow.start(sample: true);
      expect(flow.stage, VoiceStage.question);
      expect(flow.currentItemId, 'morning-tablet');
      expect(flow.language, 'hi');

      await flow.dontKnow();
      expect(flow.currentItemId, 'blood-test');
      expect(flow.currentQuestion!.choices, hasLength(2));

      await flow.submitAnswer('Monday, 7 December 2026', typed: true);
      expect(flow.stage, VoiceStage.preview);
      expect(flow.extraction!.item('blood-test')!.date, '2099-12-07');
      expect(api.answers, ['blood-test=Monday, 7 December 2026']);

      final id = await flow.confirmAndSave();
      final saved = await db.conversation(id!);
      expect(saved!.state, 'saved');
      final actions = await db.watchActionsFor(id).first;
      expect(actions, hasLength(2));
      final blood = actions.firstWhere((a) => a.itemKey == 'blood-test');
      final reminders = await db.watchRemindersFor(blood.id).first;
      expect(reminders.map((r) => r.remindAt),
          [DateTime(2099, 12, 6, 19), DateTime(2099, 12, 7, 9)]);
      final tablet = actions.firstWhere((a) => a.itemKey == 'morning-tablet');
      expect(await db.watchRemindersFor(tablet.id).first, isEmpty); // unresolved medicine: none
    });

    test('a typed answer that stays unclear moves on instead of looping', () async {
      await flow.start(sample: true);
      await flow.submitAnswer('not sure, something white', typed: true);
      expect(flow.currentItemId, 'blood-test');
    });

    test('denied microphone offers typing; extraction errors keep the draft for retry', () async {
      await flow.start();
      expect(flow.stage, VoiceStage.permissionDenied);
      expect(flow.micBlocked, isTrue);
      flow.showTyping();
      expect(flow.micBlocked, isFalse, reason: 'choosing to type is not a blocked microphone');
      api.failExtract = true;
      await flow.useTypedWords('Blood test next Monday');
      expect(flow.stage, VoiceStage.error);
      expect(flow.retry, isNotNull);
      final drafts = await db.watchConversations().first;
      expect(drafts.single.state, 'draft');
      expect(drafts.single.transcript, 'Blood test next Monday');
      api.failExtract = false;
      await flow.retry!();
      expect(flow.stage, VoiceStage.question);
    });

    test('a microphone that never starts explains itself instead of a generic error', () async {
      final f = VoiceFlow(
          api: api,
          db: db,
          speech: SpeechService(api),
          recorder: _BlockedMicRecorder(),
          prefs: () => const AppPrefs(voiceReplies: false));
      await f.start();
      expect(f.stage, VoiceStage.permissionDenied);
      expect(f.micBlocked, isTrue);

      await f.start(sample: true);
      expect(f.stage, VoiceStage.question);
      await f.listenForAnswer();
      expect(f.typingOffered, isTrue);
      expect(f.questionNote, VoiceFlow.micBlockedNote);
      f.dispose();
    });

    test('nothing actionable offers Save as Note', () async {
      final emptyApi = _EmptyApi();
      final f = VoiceFlow(
          api: emptyApi,
          db: db,
          speech: SpeechService(emptyApi),
          recorder: FakeRecorder(),
          prefs: () => const AppPrefs(voiceReplies: false));
      await f.useTypedWords('We talked about the weather.');
      expect(f.stage, VoiceStage.nothingActionable);
      final id = await f.confirmAndSave(asNote: true);
      expect((await db.conversation(id!))!.state, 'note');
      f.dispose();
    });
  });

  Widget home(List<Conversation> conversations) => ProviderScope(
        overrides: [
          recentConversationsProvider.overrideWith((ref) => Stream.value(conversations)),
          upcomingActionsProvider.overrideWith((ref) => Stream.value(const [])),
          allActionsProvider.overrideWith((ref) => Stream.value(const [])),
          prefsProvider.overrideWith((ref) => Stream.value(const AppPrefs())),
        ],
        child: const SunoDobaraApp(home: Scaffold(body: HomePage())),
      );

  testWidgets('home empty state explains the mic and offers the example', (tester) async {
    await tester.pumpWidget(home(const []));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Tap and tell me what you heard'), findsOneWidget);
    expect(find.text('Try this example'), findsOneWidget);
    expect(find.text('Read my day'), findsOneWidget);
  });

  testWidgets('a draft conversation shows Incomplete', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final draft = Conversation(
      id: 1,
      createdAt: DateTime(2026, 11, 29, 19),
      state: 'draft',
      originalTranscript: 'Blood test next Monday',
      transcript: 'Blood test next Monday',
      language: 'en',
      summary: '',
      emergency: false,
      sampleMode: false,
    );
    await tester.pumpWidget(home([draft]));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Recent conversations'), findsOneWidget);
    expect(find.text('Incomplete'), findsOneWidget);
    expect(find.text('29 Nov 2026, 7:00 PM'), findsOneWidget);
  });

  testWidgets(
      'first-use notice blocks the app until both confirmations are saved',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        prefsProvider.overrideWith((ref) => Stream.value(const AppPrefs())),
      ],
      child: const SunoDobaraApp(
        home: FirstUseNotice(child: Scaffold(body: Text('APP_READY'))),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Demo only'), findsOneWidget);
    expect(find.text('APP_READY'), findsNothing);
    await tester.scrollUntilVisible(
        find.text('I understand — continue'), 300);
    await tester.tap(find.text('I understand — continue'));
    await tester.pumpAndSettle();
    expect(find.text('APP_READY'), findsNothing);

    await tester.scrollUntilVisible(
        find.text('I confirm I am 18 or older.'), 300);
    await tester.tap(find.text('I confirm I am 18 or older.'));
    await tester.scrollUntilVisible(
        find.text(
            'I will use made-up details only, not real medical or financial information.'),
        300);
    await tester.tap(find.text(
        'I will use made-up details only, not real medical or financial information.'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.text('I understand — continue'), 300);
    await tester.tap(find.text('I understand — continue'));
    await tester.pumpAndSettle();

    expect(find.text('APP_READY'), findsOneWidget);
    expect(await db.hasAcknowledgedDemoNotice(), isTrue);
  });
}

class _EmptyApi extends FakeApi {
  @override
  Future<Extraction> extract(String transcript, {String? language}) async =>
      const Extraction(context: 'Small talk.', emergency: false, items: []);
}
