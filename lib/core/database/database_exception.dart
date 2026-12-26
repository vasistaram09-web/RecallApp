/// Typed exception thrown by FlashFlow database repositories when an
/// operation fails validation, constraint enforcement, or SQLite execution.
class DatabaseOperationException implements Exception {
  const DatabaseOperationException(
    this.message, {
    this.cause,
    this.stackTrace,
  });

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() {
    if (cause == null) return 'DatabaseOperationException: $message';
    return 'DatabaseOperationException: $message (cause: $cause)';
  }
}

/// Executes a repository database call and wraps unexpected errors into
/// [DatabaseOperationException] while preserving already-typed failures.
Future<T> runDatabaseOperation<T>(
  String contextMessage,
  Future<T> Function() action,
) async {
  try {
    return await action();
  } on DatabaseOperationException {
    rethrow;
  } catch (error, stackTrace) {
    throw DatabaseOperationException(
      contextMessage,
      cause: error,
      stackTrace: stackTrace,
    );
  }
}
