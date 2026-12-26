import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Application-wide singleton [AppDatabase] provider.
///
/// Tests can override this provider with an in-memory `AppDatabase.forTesting`.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(() {
    database.close();
  });
  return database;
});
