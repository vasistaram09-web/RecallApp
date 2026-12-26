import 'package:fsrs/fsrs.dart' as fsrs;

import 'fsrs_exception.dart';

/// Immutable configuration used to construct an [fsrs.Scheduler].
class FsrsConfig {
  FsrsConfig({
    List<double>? parameters,
    this.desiredRetention = 0.9,
    this.learningSteps = const [
      Duration(minutes: 1),
      Duration(minutes: 10),
    ],
    this.relearningSteps = const [
      Duration(minutes: 10),
    ],
    this.maximumInterval = 36500,
    this.enableFuzzing = true,
  }) : parameters = List<double>.unmodifiable(
         parameters ?? fsrs.defaultParameters,
       ) {
    validate();
  }

  /// The 21 FSRS model weights.
  final List<double> parameters;

  /// Target recall probability between `0.0` and `1.0` (exclusive).
  final double desiredRetention;

  /// Short intra-day intervals for cards in the learning state.
  final List<Duration> learningSteps;

  /// Short intra-day intervals for cards in the relearning state.
  final List<Duration> relearningSteps;

  /// Upper bound (in days) for scheduled Review-state intervals.
  final int maximumInterval;

  /// Whether FSRS applies slight random fuzzing to intervals >= 2.5 days.
  ///
  /// Disable in deterministic tests and rating-preview computations.
  final bool enableFuzzing;

  /// Validates all configuration invariants before building a scheduler.
  void validate() {
    if (desiredRetention <= 0.0 ||
        desiredRetention >= 1.0 ||
        desiredRetention.isNaN) {
      throw FsrsSchedulingException(
        'desiredRetention must be strictly between 0.0 and 1.0 (got $desiredRetention).',
        code: FsrsErrorCode.invalidConfig,
      );
    }
    if (maximumInterval < 1) {
      throw FsrsSchedulingException(
        'maximumInterval must be at least 1 day (got $maximumInterval).',
        code: FsrsErrorCode.invalidConfig,
      );
    }
    if (parameters.length != fsrs.defaultParameters.length) {
      throw FsrsSchedulingException(
        'Expected ${fsrs.defaultParameters.length} FSRS parameters, got ${parameters.length}.',
        code: FsrsErrorCode.invalidConfig,
      );
    }
    for (var i = 0; i < parameters.length; i++) {
      final value = parameters[i];
      final lower = fsrs.lowerBoundsParameters[i];
      final upper = fsrs.upperBoundsParameters[i];
      if (value.isNaN || value < lower || value > upper) {
        throw FsrsSchedulingException(
          'FSRS parameter[$i]=$value is out of bounds [$lower, $upper].',
          code: FsrsErrorCode.invalidConfig,
        );
      }
    }
    for (final step in learningSteps) {
      if (step <= Duration.zero) {
        throw const FsrsSchedulingException(
          'All learningSteps must be greater than zero.',
          code: FsrsErrorCode.invalidConfig,
        );
      }
    }
    for (final step in relearningSteps) {
      if (step <= Duration.zero) {
        throw const FsrsSchedulingException(
          'All relearningSteps must be greater than zero.',
          code: FsrsErrorCode.invalidConfig,
        );
      }
    }
  }

  /// Creates an [fsrs.Scheduler] instance from this configuration.
  fsrs.Scheduler createScheduler() {
    try {
      return fsrs.Scheduler(
        parameters: parameters,
        desiredRetention: desiredRetention,
        learningSteps: learningSteps,
        relearningSteps: relearningSteps,
        maximumInterval: maximumInterval,
        enableFuzzing: enableFuzzing,
      );
    } on ArgumentError catch (error, stackTrace) {
      throw FsrsSchedulingException(
        'Failed to initialize FSRS scheduler: ${error.message}',
        code: FsrsErrorCode.invalidConfig,
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  FsrsConfig copyWith({
    List<double>? parameters,
    double? desiredRetention,
    List<Duration>? learningSteps,
    List<Duration>? relearningSteps,
    int? maximumInterval,
    bool? enableFuzzing,
  }) {
    return FsrsConfig(
      parameters: parameters ?? this.parameters,
      desiredRetention: desiredRetention ?? this.desiredRetention,
      learningSteps: learningSteps ?? this.learningSteps,
      relearningSteps: relearningSteps ?? this.relearningSteps,
      maximumInterval: maximumInterval ?? this.maximumInterval,
      enableFuzzing: enableFuzzing ?? this.enableFuzzing,
    );
  }
}
