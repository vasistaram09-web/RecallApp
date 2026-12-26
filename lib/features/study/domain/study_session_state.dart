import '../../cards/domain/study_card.dart';
import 'review_rating.dart';
import 'scheduling_result.dart';
import 'study_mode.dart';

/// Lifecycle status of an in-memory study session.
enum StudySessionStatus {
  loading,
  empty,
  active,
  completed,
  deckNotFound,
  error,
}

/// Immutable summary produced from actual persisted review events inside a
/// study session.
class StudySessionSummary {
  const StudySessionSummary({
    required this.deckId,
    required this.deckName,
    required this.mode,
    required this.totalCards,
    required this.reviewedCount,
    required this.againCount,
    required this.hardCount,
    required this.goodCount,
    required this.easyCount,
    required this.startedAt,
    required this.completedAt,
  });

  final int deckId;
  final String deckName;
  final StudyMode mode;
  final int totalCards;
  final int reviewedCount;
  final int againCount;
  final int hardCount;
  final int goodCount;
  final int easyCount;
  final DateTime startedAt;
  final DateTime completedAt;

  Duration get duration {
    final diff = completedAt.difference(startedAt);
    return diff.isNegative ? Duration.zero : diff;
  }

  double get completionProgress {
    if (totalCards <= 0) return 0.0;
    return (reviewedCount / totalCards).clamp(0.0, 1.0);
  }
}

/// Immutable snapshot of an active, empty, completed, or failed study session.
class StudySessionState {
  const StudySessionState({
    this.status = StudySessionStatus.loading,
    required this.deckId,
    this.deckName = '',
    this.deckColor = 0xFF17B8A6,
    this.mode = StudyMode.due,
    this.queue = const [],
    this.currentIndex = 0,
    this.isAnswerRevealed = false,
    this.isSubmitting = false,
    this.reviewedCount = 0,
    this.againCount = 0,
    this.hardCount = 0,
    this.goodCount = 0,
    this.easyCount = 0,
    this.totalDeckCardCount = 0,
    this.startedAt,
    this.completedAt,
    this.cardShownAt,
    this.ratingPreviews,
    this.errorMessage,
    this.lastSubmissionError,
  });

  final StudySessionStatus status;
  final int deckId;
  final String deckName;
  final int deckColor;
  final StudyMode mode;
  final List<StudyCard> queue;
  final int currentIndex;
  final bool isAnswerRevealed;
  final bool isSubmitting;
  final int reviewedCount;
  final int againCount;
  final int hardCount;
  final int goodCount;
  final int easyCount;
  final int totalDeckCardCount;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? cardShownAt;
  final Map<ReviewRating, FsrsScheduleResult>? ratingPreviews;
  final String? errorMessage;
  final String? lastSubmissionError;

  int get totalCards => queue.length;

  int get remainingCount {
    final remaining = totalCards - reviewedCount;
    return remaining < 0 ? 0 : remaining;
  }

  /// 1-based position of the card currently on screen.
  int get displayCardNumber {
    if (totalCards == 0) return 0;
    final number = currentIndex + 1;
    return number > totalCards ? totalCards : number;
  }

  double get progress {
    if (totalCards <= 0) return 0.0;
    return (reviewedCount / totalCards).clamp(0.0, 1.0);
  }

  StudyCard? get currentCard {
    if (status != StudySessionStatus.active) return null;
    if (currentIndex < 0 || currentIndex >= queue.length) return null;
    return queue[currentIndex];
  }

  bool get hasReviewedAny => reviewedCount > 0;

  bool get isEmptyDeck => totalDeckCardCount == 0;

  StudySessionSummary toSummary() {
    final start = startedAt ?? DateTime.now();
    final end = completedAt ?? DateTime.now();
    return StudySessionSummary(
      deckId: deckId,
      deckName: deckName,
      mode: mode,
      totalCards: totalCards,
      reviewedCount: reviewedCount,
      againCount: againCount,
      hardCount: hardCount,
      goodCount: goodCount,
      easyCount: easyCount,
      startedAt: start,
      completedAt: end,
    );
  }

  StudySessionState copyWith({
    StudySessionStatus? status,
    String? deckName,
    int? deckColor,
    StudyMode? mode,
    List<StudyCard>? queue,
    int? currentIndex,
    bool? isAnswerRevealed,
    bool? isSubmitting,
    int? reviewedCount,
    int? againCount,
    int? hardCount,
    int? goodCount,
    int? easyCount,
    int? totalDeckCardCount,
    DateTime? startedAt,
    DateTime? completedAt,
    DateTime? cardShownAt,
    Map<ReviewRating, FsrsScheduleResult>? ratingPreviews,
    bool clearRatingPreviews = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? lastSubmissionError,
    bool clearLastSubmissionError = false,
  }) {
    return StudySessionState(
      status: status ?? this.status,
      deckId: deckId,
      deckName: deckName ?? this.deckName,
      deckColor: deckColor ?? this.deckColor,
      mode: mode ?? this.mode,
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      isAnswerRevealed: isAnswerRevealed ?? this.isAnswerRevealed,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      reviewedCount: reviewedCount ?? this.reviewedCount,
      againCount: againCount ?? this.againCount,
      hardCount: hardCount ?? this.hardCount,
      goodCount: goodCount ?? this.goodCount,
      easyCount: easyCount ?? this.easyCount,
      totalDeckCardCount: totalDeckCardCount ?? this.totalDeckCardCount,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      cardShownAt: cardShownAt ?? this.cardShownAt,
      ratingPreviews: clearRatingPreviews
          ? null
          : (ratingPreviews ?? this.ratingPreviews),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      lastSubmissionError: clearLastSubmissionError
          ? null
          : (lastSubmissionError ?? this.lastSubmissionError),
    );
  }
}

/// Pure selector returning the ordered queue of cards to study without
/// mutating any scheduling fields.
List<StudyCard> selectCardsForStudy(
  List<StudyCard> allCards,
  StudyMode mode, {
  DateTime? asOf,
}) {
  final nowUtc = (asOf ?? DateTime.now()).toUtc();
  final candidates = switch (mode) {
    StudyMode.due =>
      allCards
          .where((card) => !card.dueDate.toUtc().isAfter(nowUtc))
          .toList(growable: true),
    StudyMode.all => allCards.toList(growable: true),
  };

  candidates.sort((a, b) {
    final dueCompare = a.dueDate.toUtc().compareTo(b.dueDate.toUtc());
    if (dueCompare != 0) return dueCompare;
    return a.id.compareTo(b.id);
  });

  return List<StudyCard>.unmodifiable(candidates);
}

/// Formats a compact FSRS interval preview label (e.g., `<1m`, `10m`, `3d`, `2mo`).
String formatScheduledInterval(Duration interval) {
  if (interval.isNegative || interval.inSeconds < 60) {
    return '<1m';
  }
  if (interval.inMinutes < 60) {
    return '${interval.inMinutes}m';
  }
  if (interval.inHours < 24) {
    return '${interval.inHours}h';
  }
  if (interval.inDays < 30) {
    return '${interval.inDays}d';
  }
  if (interval.inDays < 365) {
    final months = (interval.inDays / 30).round();
    return '${months}mo';
  }
  final years = (interval.inDays / 365).toStringAsFixed(1);
  return '${years}y';
}

/// Formats a session duration into a concise, human-readable label.
String formatSessionDuration(Duration duration) {
  final totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  if (totalSeconds < 60) {
    return '${totalSeconds}s';
  }
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  if (minutes < 60) {
    return seconds == 0 ? '${minutes}m' : '${minutes}m ${seconds}s';
  }
  final hours = minutes ~/ 60;
  final remMinutes = minutes % 60;
  return remMinutes == 0 ? '${hours}h' : '${hours}h ${remMinutes}m';
}
