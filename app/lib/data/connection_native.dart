import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// SQLite file in the app's private documents folder (Android and iOS).
/// Conversations stay on the phone; nothing is stored on the server.
QueryExecutor openAppDatabase() => LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      return NativeDatabase.createInBackground(File(p.join(dir.path, 'suno_dobara.sqlite')));
    });
