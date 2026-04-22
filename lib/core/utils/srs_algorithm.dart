import '../../data/models/models.dart';

class SrsAlgorithm {
  static SrsData applyRating(SrsData data, SrsRating rating) {
    double ef = data.easinessFactor;
    int interval = data.intervalDays;
    int reps = data.repetitions;

    switch (rating) {
      case SrsRating.again:
      case SrsRating.hard:
        interval = 1;
        reps = 0;
        ef = (ef - 0.2).clamp(1.3, 2.5);
        break;

      case SrsRating.good:
        if (reps == 0) {
          interval = 1;
        } else if (reps == 1) {
          interval = 6;
        } else {
          interval = (interval * ef).round();
        }
        reps++;
        break;

      case SrsRating.easy:
        if (reps == 0) {
          interval = 1;
        } else if (reps == 1) {
          interval = 6;
        } else {
          interval = (interval * ef * 1.3).round();
        }
        reps++;
        ef = (ef + 0.1).clamp(1.3, 2.5);
        break;
    }

    final nextReview = DateTime.now().add(Duration(days: interval));

    return data.copyWith(
      easinessFactor: ef,
      intervalDays: interval,
      repetitions: reps,
      nextReviewDate: nextReview,
    );
  }

  static bool isDue(SrsData? data) {
    if (data == null) return true;
    if (data.nextReviewDate == null) return true;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final reviewDate = DateTime(
      data.nextReviewDate!.year,
      data.nextReviewDate!.month,
      data.nextReviewDate!.day,
    );
    return reviewDate.compareTo(today) <= 0;
  }
}
