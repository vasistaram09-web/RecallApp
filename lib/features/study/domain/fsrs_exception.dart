/// Error categories surfaced by FlashFlow's FSRS scheduling module.
enum FsrsErrorCode {
  invalidConfig,
  invalidState,
  invalidRating,
  invalidDate,
  cardNotFound,
  duplicateSubmission,
  persistenceFailure,
}

/// Typed exception thrown when FSRS configuration, input validation,
/// scheduling, or transactional persistence fails.
class FsrsSchedulingException implements Exception {
  const FsrsSchedulingException(
    this.message, {
    required this.code,
    this.cause,
    this.stackTrace,
  });

  final String message;
  final FsrsErrorCode code;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() {
    if (cause == null) {
      return 'FsrsSchedulingException(${code.name}): $message';
    }
    return 'FsrsSchedulingException(${code.name}): $message (cause: $cause)';
  }
}
