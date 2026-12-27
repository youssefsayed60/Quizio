import 'package:flutter_test/flutter_test.dart';
import 'package:quizio/features/flashcard/data/models/flashcard_model.dart';
import 'package:quizio/features/flashcard/domain/sm2/sm2_scheduler.dart';

FlashcardModel _card({
  int repetitions = 0,
  double easinessFactor = 2.5,
  int intervalDays = 0,
}) {
  final now = DateTime(2026, 1, 1);
  return FlashcardModel(
    id: 'c1',
    deckId: 'd1',
    front: 'Q',
    back: 'A',
    createdAt: now,
    updatedAt: now,
    repetitions: repetitions,
    easinessFactor: easinessFactor,
    intervalDays: intervalDays,
  );
}

void main() {
  final now = DateTime(2026, 6, 1, 12);

  group('Sm2Scheduler', () {
    test('first correct review schedules +1 day', () {
      final result = Sm2Scheduler.review(_card(), ReviewQuality.good, now: now);
      expect(result.repetitions, 1);
      expect(result.intervalDays, 1);
      expect(result.nextReviewAt, DateTime(2026, 6, 2));
    });

    test('second correct review schedules +6 days', () {
      final result = Sm2Scheduler.review(
        _card(repetitions: 1, intervalDays: 1),
        ReviewQuality.good,
        now: now,
      );
      expect(result.repetitions, 2);
      expect(result.intervalDays, 6);
    });

    test('later intervals grow by easiness factor', () {
      final result = Sm2Scheduler.review(
        _card(repetitions: 3, intervalDays: 10, easinessFactor: 2.5),
        ReviewQuality.good,
        now: now,
      );
      expect(result.intervalDays, 25); // 10 * 2.5
      expect(result.easinessFactor, greaterThan(2.5));
    });

    test('again resets repetitions and schedules soon', () {
      final result = Sm2Scheduler.review(
        _card(repetitions: 4, intervalDays: 20),
        ReviewQuality.again,
        now: now,
      );
      expect(result.repetitions, 0);
      expect(result.intervalDays, 0);
      expect(result.nextReviewAt.isAfter(now), isTrue);
      expect(
        result.nextReviewAt.difference(now).inMinutes,
        Sm2Scheduler.againDelayMinutes,
      );
    });

    test('hard grows interval slower than good', () {
      final hard = Sm2Scheduler.review(
        _card(repetitions: 3, intervalDays: 10),
        ReviewQuality.hard,
        now: now,
      );
      final good = Sm2Scheduler.review(
        _card(repetitions: 3, intervalDays: 10),
        ReviewQuality.good,
        now: now,
      );
      expect(hard.intervalDays, lessThan(good.intervalDays));
    });

    test('easy grows interval faster than good', () {
      final easy = Sm2Scheduler.review(
        _card(repetitions: 3, intervalDays: 10),
        ReviewQuality.easy,
        now: now,
      );
      final good = Sm2Scheduler.review(
        _card(repetitions: 3, intervalDays: 10),
        ReviewQuality.good,
        now: now,
      );
      expect(easy.intervalDays, greaterThan(good.intervalDays));
    });

    test('easiness factor never drops below 1.3', () {
      var result = Sm2Scheduler.review(
        _card(easinessFactor: 1.3),
        ReviewQuality.again,
        now: now,
      );
      expect(result.easinessFactor, greaterThanOrEqualTo(1.3));
      result = Sm2Scheduler.review(
        _card(easinessFactor: 1.3),
        ReviewQuality.again,
        now: now,
      );
      expect(result.easinessFactor, 1.3);
    });
  });
}
