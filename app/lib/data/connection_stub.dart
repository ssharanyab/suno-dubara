import 'package:drift/drift.dart';

/// Only the browser build stores data; tests pass their own executor.
QueryExecutor openAppDatabase() =>
    throw UnsupportedError('SunoDobara stores data in the browser only.');
