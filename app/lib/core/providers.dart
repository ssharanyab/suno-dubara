import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_database.dart';
import '../services/api_client.dart';
import '../services/speech_service.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final apiProvider = Provider<ApiClient>((ref) => ApiClient());

final speechProvider =
    Provider<SpeechService>((ref) => SpeechService(ref.watch(apiProvider)));

/// User preferences stored in the browser database.
class AppPrefs {
  const AppPrefs({
    this.voiceReplies = true,
    this.dayBefore = const TimeOfDay(hour: 19, minute: 0),
    this.sameDay = const TimeOfDay(hour: 9, minute: 0),
    this.largeText = false,
  });

  factory AppPrefs.fromMap(Map<String, String> m) => AppPrefs(
        voiceReplies: m['voice_replies'] != 'false',
        dayBefore: parseTime(m['reminder_day_before']) ??
            const TimeOfDay(hour: 19, minute: 0),
        sameDay: parseTime(m['reminder_same_day']) ??
            const TimeOfDay(hour: 9, minute: 0),
        largeText: m['large_text'] == 'true',
      );

  final bool voiceReplies;
  final TimeOfDay dayBefore;
  final TimeOfDay sameDay;
  final bool largeText;
}

TimeOfDay? parseTime(String? value) {
  if (value == null) return null;
  final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value);
  if (m == null) return null;
  final h = int.parse(m.group(1)!), min = int.parse(m.group(2)!);
  if (h > 23 || min > 59) return null;
  return TimeOfDay(hour: h, minute: min);
}

String timeKey(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

final prefsProvider = StreamProvider<AppPrefs>((ref) =>
    ref.watch(databaseProvider).watchSettings().map(AppPrefs.fromMap));

AppPrefs currentPrefs(WidgetRef ref) =>
    ref.read(prefsProvider).valueOrNull ?? const AppPrefs();

final recentConversationsProvider = StreamProvider<List<Conversation>>(
    (ref) => ref.watch(databaseProvider).watchConversations(limit: 3));

final allConversationsProvider = StreamProvider<List<Conversation>>(
    (ref) => ref.watch(databaseProvider).watchConversations());

final upcomingActionsProvider = StreamProvider<List<ActionWithConversation>>(
    (ref) => ref.watch(databaseProvider).watchUpcoming(limit: 3));

final allActionsProvider = StreamProvider<List<ActionWithConversation>>(
    (ref) => ref.watch(databaseProvider).watchUpcoming());
