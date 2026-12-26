/// Immutable domain entity representing a single persisted review entry.
class ReviewLog {
  const ReviewLog({
    required this.id,
    required this.cardId,
    required this.rating,
    required this.reviewedAt,
    required this.elapsedDays,
    required this.scheduledDays,
  });

  final int id;
  final int cardId;

  /// Rating grade: `1=Again`, `2=Hard`, `3=Good`, `4=Easy`.
  final int rating;
  final DateTime reviewedAt;
  final int elapsedDays;
  final int scheduledDays;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReviewLog &&
        other.id == id &&
        other.cardId == cardId &&
        other.rating == rating &&
        other.reviewedAt == reviewedAt &&
        other.elapsedDays == elapsedDays &&
        other.scheduledDays == scheduledDays;
  }

  @override
  int get hashCode =>
      Object.hash(id, cardId, rating, reviewedAt, elapsedDays, scheduledDays);
}
