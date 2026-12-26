import 'package:fsrs/fsrs.dart' as fsrs;

import 'fsrs_exception.dart';

/// Application-level review rating mapped directly onto [fsrs.Rating].
enum ReviewRating {
  again(1, 'Again', fsrs.Rating.again),
  hard(2, 'Hard', fsrs.Rating.hard),
  good(3, 'Good', fsrs.Rating.good),
  easy(4, 'Easy', fsrs.Rating.easy);

  const ReviewRating(this.value, this.label, this.fsrsRating);

  /// Integer grade persisted in SQLite `review_logs.rating` (`1..4`).
  final int value;

  /// Human-readable rating label.
  final String label;

  /// Corresponding enum value from the `fsrs` package.
  final fsrs.Rating fsrsRating;

  static ReviewRating fromValue(int value) {
    return switch (value) {
      1 => ReviewRating.again,
      2 => ReviewRating.hard,
      3 => ReviewRating.good,
      4 => ReviewRating.easy,
      _ => throw FsrsSchedulingException(
        'Invalid review rating value: $value. Expected 1 (Again) through 4 (Easy).',
        code: FsrsErrorCode.invalidRating,
      ),
    };
  }
}
