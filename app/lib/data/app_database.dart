import 'dart:convert';

import 'package:drift/drift.dart';

import '../models/extraction.dart';
import 'connection.dart';

part 'app_database.g.dart';

/// A retold conversation. `state` is `draft` (not yet confirmed), `saved` or `note`.
class Conversations extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
  TextColumn get state => text().withDefault(const Constant('draft'))();
  TextColumn get originalTranscript => text()();
  TextColumn get transcript => text()();
  TextColumn get language => text().withDefault(const Constant('en'))();
  TextColumn get summary => text().withDefault(const Constant(''))();
  BoolColumn get emergency => boolean().withDefault(const Constant(false))();
  BoolColumn get sampleMode => boolean().withDefault(const Constant(false))();

  /// Last extraction JSON, so a draft can be resumed after refresh or an error.
  TextColumn get extractionJson => text().nullable()();
}

@DataClassName('SavedAction')
class SavedActions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get conversationId =>
      integer().references(Conversations, #id, onDelete: KeyAction.cascade)();
  TextColumn get itemKey => text()();
  TextColumn get category => text()();
  TextColumn get status => text()();
  TextColumn get sourcePhrase => text().nullable()();
  TextColumn get displayText => text()();
  TextColumn get spokenText => text()();
  TextColumn get actionDate => text().nullable()();
  TextColumn get actionTime => text().nullable()();
  TextColumn get amount => text().nullable()();
  TextColumn get risk => text().nullable()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();

  /// "Checked with source": who the user says confirmed it, and when they reported it.
  TextColumn get checkedSource => text().nullable()();
  DateTimeColumn get checkedAt => dateTime().nullable()();

  /// Medicine reminders need a time the user explicitly confirmed.
  BoolColumn get timeConfirmed =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get remindToAsk => boolean().withDefault(const Constant(false))();
}

class Reminders extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get actionId =>
      integer().references(SavedActions, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get remindAt => dateTime()();

  /// `action` (do it) or `ask` (remind me to ask about an unresolved item).
  TextColumn get kind => text().withDefault(const Constant('action'))();
  BoolColumn get fired => boolean().withDefault(const Constant(false))();
}

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

class ActionWithConversation {
  const ActionWithConversation(this.action, this.conversation);
  final SavedAction action;
  final Conversation conversation;
}

class DueReminder {
  const DueReminder(this.reminder, this.action);
  final Reminder reminder;
  final SavedAction action;
}

@DriftDatabase(tables: [Conversations, SavedActions, Reminders, AppSettings])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? openAppDatabase());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await customStatement(
                "ALTER TABLE saved_action_items ADD COLUMN spoken_text TEXT NOT NULL DEFAULT ''");
            await customStatement(
                'ALTER TABLE saved_action_items ADD COLUMN risk TEXT');
          }

          await m.createTable(conversations);
          await m.createTable(savedActions);
          await m.createTable(reminders);
          await m.createTable(appSettings);

          await customStatement('''
            INSERT INTO conversations
              (id, created_at, state, original_transcript, transcript, language,
               summary, emergency, sample_mode)
            SELECT id, created_at, 'saved', transcript, transcript, language,
                   summary, 0, sample_mode
            FROM saved_conversations
          ''');
          await customStatement('''
            INSERT INTO saved_actions
              (conversation_id, item_key, category, status, source_phrase,
               display_text, spoken_text, action_date, action_time, amount, risk)
            SELECT conversation_id, id, category, status, source_phrase,
                   display_text,
                   CASE WHEN spoken_text = '' THEN display_text ELSE spoken_text END,
                   action_date, action_time, amount, risk
            FROM saved_action_items
          ''');
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  // ---------- conversations ----------

  Future<int> createDraft({
    required String transcript,
    required String language,
    required bool sampleMode,
  }) =>
      into(conversations).insert(ConversationsCompanion.insert(
        originalTranscript: transcript,
        transcript: transcript,
        language: Value(language),
        sampleMode: Value(sampleMode),
      ));

  Future<void> updateDraft(
    int id, {
    String? transcript,
    Extraction? extraction,
  }) =>
      (update(conversations)..where((c) => c.id.equals(id))).write(
        ConversationsCompanion(
          transcript: transcript == null ? const Value.absent() : Value(transcript),
          extractionJson: extraction == null
              ? const Value.absent()
              : Value(jsonEncode(extraction.toJson())),
          summary: extraction == null
              ? const Value.absent()
              : Value(extraction.context),
          emergency: extraction == null
              ? const Value.absent()
              : Value(extraction.emergency),
          sampleMode: extraction == null
              ? const Value.absent()
              : Value(extraction.sampleMode),
        ),
      );

  Future<Conversation?> conversation(int id) =>
      (select(conversations)..where((c) => c.id.equals(id))).getSingleOrNull();

  Stream<Conversation?> watchConversation(int id) =>
      (select(conversations)..where((c) => c.id.equals(id)))
          .watchSingleOrNull();

  Stream<List<Conversation>> watchConversations({int? limit}) {
    final query = select(conversations)
      ..orderBy([(c) => OrderingTerm.desc(c.createdAt)]);
    if (limit != null) query.limit(limit);
    return query.watch();
  }

  /// Confirm & Save: store the reviewed savedActions and default reminders.
  Future<void> saveConversation({
    required int conversationId,
    required Extraction extraction,
    required String transcript,
    required bool asNote,
    required List<DateTime> Function(ActionItem item) remindersFor,
  }) {
    return transaction(() async {
      await (update(conversations)..where((c) => c.id.equals(conversationId)))
          .write(ConversationsCompanion(
        state: Value(asNote ? 'note' : 'saved'),
        transcript: Value(transcript),
        summary: Value(extraction.context),
        emergency: Value(extraction.emergency),
        sampleMode: Value(extraction.sampleMode),
        extractionJson: Value(jsonEncode(extraction.toJson())),
      ));
      await (delete(savedActions)
            ..where((a) => a.conversationId.equals(conversationId)))
          .go();
      for (final item in extraction.items) {
        final actionId = await into(savedActions).insert(SavedActionsCompanion.insert(
          conversationId: conversationId,
          itemKey: item.id,
          category: item.category,
          status: item.status.name,
          sourcePhrase: Value(item.sourcePhrase),
          displayText: item.displayText,
          spokenText: item.spokenText,
          actionDate: Value(item.date),
          actionTime: Value(item.time),
          amount: Value(item.amount),
          risk: Value(item.risk),
        ));
        for (final at in remindersFor(item)) {
          await into(reminders).insert(
              RemindersCompanion.insert(actionId: actionId, remindAt: at));
        }
      }
    });
  }

  Future<void> deleteConversation(int id) =>
      (delete(conversations)..where((c) => c.id.equals(id))).go();

  Future<void> deleteAll() => transaction(() async {
        await delete(reminders).go();
        await delete(savedActions).go();
        await delete(conversations).go();
      });

  // ---------- savedActions ----------

  Stream<List<SavedAction>> watchActionsFor(int conversationId) =>
      (select(savedActions)..where((a) => a.conversationId.equals(conversationId)))
          .watch();

  /// Open savedActions from saved conversations: overdue first, then by date, undated last.
  Stream<List<ActionWithConversation>> watchUpcoming({int? limit}) {
    final query = select(savedActions).join([
      innerJoin(conversations, conversations.id.equalsExp(savedActions.conversationId)),
    ])
      ..where(savedActions.done.equals(false) &
          conversations.state.equals('saved'));
    return query.watch().map((rows) {
      final list = [
        for (final r in rows)
          ActionWithConversation(r.readTable(savedActions), r.readTable(conversations))
      ];
      final today = DateTime.now();
      final todayKey =
          '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      int rank(SavedAction a) {
        final d = a.actionDate;
        if (d == null) return 2;
        return d.compareTo(todayKey) < 0 ? 0 : 1;
      }

      list.sort((a, b) {
        final r = rank(a.action).compareTo(rank(b.action));
        if (r != 0) return r;
        final da = a.action.actionDate ?? '';
        final db = b.action.actionDate ?? '';
        final d = da.compareTo(db);
        if (d != 0) return d;
        return b.conversation.createdAt.compareTo(a.conversation.createdAt);
      });
      return limit == null ? list : list.take(limit).toList();
    });
  }

  Future<void> updateAction(int id, SavedActionsCompanion changes) =>
      (update(savedActions)..where((a) => a.id.equals(id))).write(changes);

  Future<void> deleteAction(int id) =>
      (delete(savedActions)..where((a) => a.id.equals(id))).go();

  // ---------- reminders ----------

  Stream<List<Reminder>> watchRemindersFor(int actionId) =>
      (select(reminders)
            ..where((r) => r.actionId.equals(actionId) & r.fired.equals(false))
            ..orderBy([(r) => OrderingTerm.asc(r.remindAt)]))
          .watch();

  Future<void> addReminder(int actionId, DateTime at, {String kind = 'action'}) =>
      into(reminders).insert(RemindersCompanion.insert(
          actionId: actionId, remindAt: at, kind: Value(kind)));

  Future<void> deleteReminder(int id) =>
      (delete(reminders)..where((r) => r.id.equals(id))).go();

  Future<void> clearReminders(int actionId, {String? kind}) =>
      (delete(reminders)
            ..where((r) =>
                r.actionId.equals(actionId) &
                (kind == null ? const Constant(true) : r.kind.equals(kind))))
          .go();

  Future<void> markFired(int id) =>
      (update(reminders)..where((r) => r.id.equals(id)))
          .write(const RemindersCompanion(fired: Value(true)));

  Future<List<DueReminder>> dueReminders(DateTime now) async {
    final query = select(reminders).join([
      innerJoin(savedActions, savedActions.id.equalsExp(reminders.actionId)),
    ])
      ..where(reminders.fired.equals(false) &
          savedActions.done.equals(false) &
          reminders.remindAt.isSmallerOrEqualValue(now));
    final rows = await query.get();
    return [
      for (final r in rows) DueReminder(r.readTable(reminders), r.readTable(savedActions))
    ];
  }

  // ---------- settings ----------

  Stream<Map<String, String>> watchSettings() => select(appSettings)
      .watch()
      .map((rows) => {for (final r in rows) r.key: r.value});

  Future<void> setSetting(String key, String value) =>
      into(appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(key: key, value: value));

  Future<bool> hasAcknowledgedDemoNotice() async {
    final setting = await (select(appSettings)
          ..where((row) => row.key.equals('demo_notice_accepted_v1')))
        .getSingleOrNull();
    return setting?.value == 'true';
  }

  Future<void> acknowledgeDemoNotice() =>
      setSetting('demo_notice_accepted_v1', 'true');
}
