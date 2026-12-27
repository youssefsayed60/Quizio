import '../../data/models/flashcard_model.dart';

/// Result of applying an SM-2 review to a flashcard.
class Sm2Result {
  final int repetitions;
  final double easinessFactor;
  final int intervalDays;
  final DateTime nextReviewAt;

  const Sm2Result({
    required this.repetitions,
    required this.easinessFactor,
    required this.intervalDays,
    required this.nextReviewAt,
  });
}

/// SuperMemo-2 spaced repetition scheduler.
///
/// EF starts at 2.5 and is updated after every review:
///   EF' = EF + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)), clamped to >= 1.3
///
/// Intervals:
///   first success  -> 1 day
///   second success -> 6 days
///   later          -> round(previousInterval * EF)
///   Again (q < 3)  -> resets repetitions, due again immediately
///   Hard (q = 3)   -> keeps progress, interval * 1.2
///   Easy (q = 5)   -> interval * 1.3 bonus on top of the standard step
class Sm2Scheduler {
  Sm2Scheduler._();

  static const double initialEase = 2.5;
  static const double minEase = 1.3;

  /// Minutes before an "Again" card becomes due again within the same day.
  static const int againDelayMinutes = 10;

  static Sm2Result review(
    FlashcardModel card,
    ReviewQuality quality, {
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final q = quality.sm2Quality;

    final newEf = _nextEaseFactor(card.easinessFactor, q);
    final successful = q >= 3;

    int newRepetitions;
    int newIntervalDays;
    DateTime nextReview;

    if (!successful) {
      // Failed recall: reset the repetition count and make the card
      // due again shortly (still counts as "due today" for revision).
      newRepetitions = 0;
      newIntervalDays = 0;
      nextReview = current.add(const Duration(minutes: againDelayMinutes));
    } else {
      newRepetitions = card.repetitions + 1;
      final baseInterval = _baseInterval(card, newRepetitions, newEf);
      newIntervalDays = switch (quality) {
        ReviewQuality.hard => (baseInterval * 1.2).round().clamp(1, 1 << 30),
        ReviewQuality.easy => (baseInterval * 1.3).round().clamp(1, 1 << 30),
        _ => baseInterval,
      };
      nextReview = DateTime(
        current.year,
        current.month,
        current.day,
      ).add(Duration(days: newIntervalDays));
    }

    return Sm2Result(
      repetitions: newRepetitions,
      easinessFactor: newEf,
      intervalDays: newIntervalDays,
      nextReviewAt: nextReview,
    );
  }

  static int _baseInterval(
    FlashcardModel card,
    int repetitions,
    double ease,
  ) {
    if (repetitions <= 1) return 1;
    if (repetitions == 2) return 6;
    return (card.intervalDays * ease).round().clamp(1, 1 << 30);
  }

  static double _nextEaseFactor(double currentEf, int quality) {
    final ef = currentEf +
        (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));
    return ef < minEase ? minEase : ef;
  }
}
