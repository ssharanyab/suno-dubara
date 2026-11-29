import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../models/action_item.dart';

part 'app_database.g.dart';

class SavedConversations extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get transcript => text()();
  TextColumn get summary => text()();
  TextColumn get language => text()();
  BoolColumn get sampleMode => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
}

class SavedActionItems extends Table {
  TextColumn get id => text()();
  IntColumn get conversationId => integer()
      .references(SavedConversations, #id, onDelete: KeyAction.cascade)();
  TextColumn get category => text()();
  TextColumn get displayText => text()();
  TextColumn get spokenText => text().withDefault(const Constant(''))();
  TextColumn get status => text()();
  TextColumn get sourcePhrase => text().nullable()();
  TextColumn get actionDate => text().nullable()();
  TextColumn get actionTime => text().nullable()();
  TextColumn get amount => text().nullable()();
  TextColumn get risk => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [SavedConversations, SavedActionItems])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(
          executor ??
              driftDatabase(
                name: 'suno_dobara',
                web: DriftWebOptions(
                  sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                  driftWorker: Uri.parse('drift_worker.dart.js'),
                ),
              ),
        );

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(savedActionItems, savedActionItems.spokenText);
            await m.addColumn(savedActionItems, savedActionItems.risk);
          }
        },
      );

  Future<int> saveConversation({
    required String transcript,
    required String summary,
    required String language,
    required bool sampleMode,
    required List<ActionItem> items,
  }) {
    return transaction(() async {
      final conversationId = await into(savedConversations).insert(
        SavedConversationsCompanion.insert(
          transcript: transcript,
          summary: summary,
          language: language,
          sampleMode: Value(sampleMode),
        ),
      );
      for (final item in items) {
        await into(savedActionItems).insert(
          SavedActionItemsCompanion.insert(
            id: item.id,
            conversationId: conversationId,
            category: item.category,
            displayText: item.displayText,
            spokenText: Value(item.spokenText),
            status: item.status.name,
            sourcePhrase: Value(item.sourcePhrase),
            actionDate: Value(item.date),
            actionTime: Value(item.time),
            amount: Value(item.amount),
            risk: Value(item.risk),
          ),
        );
      }
      return conversationId;
    });
  }

  Future<List<SavedConversation>> recentConversations() =>
      (select(savedConversations)
            ..orderBy([(row) => OrderingTerm.desc(row.createdAt)])
            ..limit(3))
          .get();

  Future<List<SavedConversation>> allConversations() =>
      (select(savedConversations)
            ..orderBy([(row) => OrderingTerm.desc(row.createdAt)]))
          .get();

  Future<List<SavedActionItem>> upcomingActions() => (select(savedActionItems)
        ..where((row) => row.status.equals('clear'))
        ..orderBy([(row) => OrderingTerm.asc(row.actionDate)])
        ..limit(3))
      .get();

  Future<List<SavedActionItem>> actionsForConversation(int id) =>
      (select(savedActionItems)..where((row) => row.conversationId.equals(id)))
          .get();

  Future<void> deleteAll() async {
    await transaction(() async {
      await delete(savedActionItems).go();
      await delete(savedConversations).go();
    });
  }
}
