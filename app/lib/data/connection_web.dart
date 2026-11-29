import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';
import 'package:sqlite3/wasm.dart';

/// SQLite (WASM) in the page, persisted to IndexedDB in this browser.
///
/// This avoids shared/dedicated workers, which some browsers and embedded
/// webviews block or do not support (e.g. SharedWorker on Android Chrome).
/// Trade-off: use one tab at a time.
QueryExecutor openAppDatabase() => LazyDatabase(() async {
      final sqlite3 = await WasmSqlite3.loadFromUrl(Uri.base.resolve('sqlite3.wasm'));
      final fileSystem = await IndexedDbFileSystem.open(dbName: 'suno_dobara');
      sqlite3.registerVirtualFileSystem(fileSystem, makeDefault: true);
      // Keep the filename used by the previous Drift web setup.
      return WasmDatabase(sqlite3: sqlite3, path: '/database', fileSystem: fileSystem);
    });
