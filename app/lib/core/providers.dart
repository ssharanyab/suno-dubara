import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_database.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final voiceRepliesProvider = StateProvider<bool>((ref) => true);
