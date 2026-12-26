import '../../../core/database/app_database.dart';
import '../domain/review_log.dart';

extension ReviewLogRowMapper on ReviewLogRow {
  ReviewLog toDomain() {
    return ReviewLog(
      id: id,
      cardId: cardId,
      rating: rating,
      reviewedAt: reviewedAt,
      elapsedDays: elapsedDays,
      scheduledDays: scheduledDays,
    );
  }
}
