import '../core/constants/app_constants.dart';
import '../core/data/quran_data.dart';
import '../models/models.dart';

class SurahProgress {
  final SurahInfo surah;
  final Set<int> memorizedAyahs;
  final Set<int> revisedAyahs;
  final int lastAyahReached;
  final String status; // mastered, needs_consolidation, in_progress, not_started, needs_review
  final int memRecordsCount;
  final int revRecordsCount;
  final double? avgMemScore;
  final double? avgRevScore;
  final List<MemorizationRecord> memRecords;
  final List<RevisionRecord> revRecords;
  final bool needsIntensiveReview;

  const SurahProgress({
    required this.surah,
    required this.memorizedAyahs,
    required this.revisedAyahs,
    required this.lastAyahReached,
    required this.status,
    required this.memRecordsCount,
    required this.revRecordsCount,
    this.avgMemScore,
    this.avgRevScore,
    required this.memRecords,
    required this.revRecords,
    required this.needsIntensiveReview,
  });

  int get memorizedCount => memorizedAyahs.length;
  bool get isFullyMemorized => memorizedCount >= surah.ayahCount;
  double get completionRatio => surah.ayahCount == 0 ? 0 : (memorizedCount / surah.ayahCount).clamp(0.0, 1.0);
}

class JuzProgress {
  final int juzNumber;
  final int totalAyahs;
  final int memorizedAyahs;
  final bool needsReview;

  const JuzProgress({
    required this.juzNumber,
    required this.totalAyahs,
    required this.memorizedAyahs,
    required this.needsReview,
  });

  double get completionRatio => totalAyahs == 0 ? 0 : (memorizedAyahs / totalAyahs).clamp(0.0, 1.0);
  bool get isCompleted => memorizedAyahs >= totalAyahs;
}

class QuranAchievementSummary {
  final List<SurahProgress> surahProgressList;
  final List<JuzProgress> juzProgressList;
  final int totalMemorizedAyahs;
  final int completedSurahsCount;
  final int inProgressSurahsCount;
  final int consolidationSurahsCount;
  final int needsReviewSurahsCount;
  final int notStartedSurahsCount;
  final int completedJuzCount;

  const QuranAchievementSummary({
    required this.surahProgressList,
    required this.juzProgressList,
    required this.totalMemorizedAyahs,
    required this.completedSurahsCount,
    required this.inProgressSurahsCount,
    required this.consolidationSurahsCount,
    required this.needsReviewSurahsCount,
    required this.notStartedSurahsCount,
    required this.completedJuzCount,
  });

  double get overallCompletionPercent =>
      (totalMemorizedAyahs / QuranData.totalAyahs * 100).clamp(0.0, 100.0);
}

/// Computes exact Quran achievement from real MemorizationRecords & RevisionRecords.
/// A surah is NEVER marked fully memorized unless EVERY ayah from 1..ayahCount
/// is actually covered by recorded memorization entries!
class QuranProgressService {
  QuranProgressService._();

  static QuranAchievementSummary compute({
    required List<MemorizationRecord> memRecords,
    required List<RevisionRecord> revRecords,
  }) {
    final Map<int, List<MemorizationRecord>> memBySurah = {};
    final Map<int, List<RevisionRecord>> revBySurah = {};

    for (final r in memRecords) {
      memBySurah.putIfAbsent(r.surahNumber, () => []).add(r);
    }
    for (final r in revRecords) {
      revBySurah.putIfAbsent(r.surahNumber, () => []).add(r);
    }

    final List<SurahProgress> surahList = [];
    final Map<int, Set<int>> memorizedSetBySurah = {};
    final Set<int> reviewFlaggedSurahs = {};

    int totalMemAyahs = 0;
    int completedCount = 0;
    int inProgressCount = 0;
    int consolidationCount = 0;
    int needsReviewCount = 0;
    int notStartedCount = 0;

    for (final surah in QuranData.surahs) {
      final mRecs = (memBySurah[surah.number] ?? [])
        ..sort((a, b) => b.recordDate.compareTo(a.recordDate));
      final rRecs = (revBySurah[surah.number] ?? [])
        ..sort((a, b) => b.recordDate.compareTo(a.recordDate));

      final Set<int> memAyahs = {};
      int maxAyah = 0;
      double memScoreSum = 0;
      bool hasConsolidation = false;
      bool hasNeedsReviewFromMem = false;

      for (final r in mRecs) {
        final from = r.ayahFrom.clamp(1, surah.ayahCount);
        final to = r.ayahTo.clamp(from, surah.ayahCount);
        for (int a = from; a <= to; a++) {
          memAyahs.add(a);
        }
        if (to > maxAyah) maxAyah = to;
        memScoreSum += r.score;
        if (r.masteryLevel == AppConstants.masteryNeedsConsolidation) {
          hasConsolidation = true;
        }
        if (r.masteryLevel == AppConstants.masteryNeedsReview) {
          hasNeedsReviewFromMem = true;
        }
      }

      final Set<int> revAyahs = {};
      double revScoreSum = 0;
      bool latestRevNeedsIntensive = false;
      for (final r in rRecs) {
        final from = r.ayahFrom.clamp(1, surah.ayahCount);
        final to = r.ayahTo.clamp(from, surah.ayahCount);
        for (int a = from; a <= to; a++) {
          revAyahs.add(a);
        }
        revScoreSum += r.score;
      }
      if (rRecs.isNotEmpty) {
        latestRevNeedsIntensive = rRecs.first.needsIntensiveReview || rRecs.first.score < 6.0;
      }

      final isFull = memAyahs.length >= surah.ayahCount;
      final avgMem = mRecs.isEmpty ? null : memScoreSum / mRecs.length;
      final avgRev = rRecs.isEmpty ? null : revScoreSum / rRecs.length;
      final needsIntensive = latestRevNeedsIntensive || (hasNeedsReviewFromMem && rRecs.isEmpty);

      // Determine color status strictly from actual records
      String status;
      if (memAyahs.isEmpty && rRecs.isEmpty) {
        status = AppConstants.masteryNotStarted;
        notStartedCount++;
      } else if (needsIntensive) {
        status = AppConstants.masteryNeedsReview;
        needsReviewCount++;
        reviewFlaggedSurahs.add(surah.number);
      } else if (isFull) {
        // Fully memorized: check mastery quality
        final latestMemMastery = mRecs.isNotEmpty ? mRecs.first.masteryLevel : AppConstants.masteryMastered;
        final poorScore = (avgMem != null && avgMem < 7.5) || (avgRev != null && avgRev < 7.0);
        if (latestMemMastery == AppConstants.masteryNeedsConsolidation || (hasConsolidation && (avgMem ?? 10) < 8.5) || poorScore) {
          status = AppConstants.masteryNeedsConsolidation;
          consolidationCount++;
        } else {
          status = AppConstants.masteryMastered;
          completedCount++;
        }
      } else {
        // Partial memorization MUST be blue (in_progress) or yellow if weak consolidation
        if (hasConsolidation && memAyahs.isNotEmpty) {
          status = AppConstants.masteryNeedsConsolidation;
          consolidationCount++;
        } else {
          status = AppConstants.masteryInProgress;
          inProgressCount++;
        }
      }

      memorizedSetBySurah[surah.number] = memAyahs;
      totalMemAyahs += memAyahs.length;

      surahList.add(SurahProgress(
        surah: surah,
        memorizedAyahs: memAyahs,
        revisedAyahs: revAyahs,
        lastAyahReached: maxAyah,
        status: status,
        memRecordsCount: mRecs.length,
        revRecordsCount: rRecs.length,
        avgMemScore: avgMem,
        avgRevScore: avgRev,
        memRecords: mRecs,
        revRecords: rRecs,
        needsIntensiveReview: needsIntensive,
      ));
    }

    // Calculate exact 30 Juz progress from ayah sets
    final List<JuzProgress> juzList = [];
    int completedJuz = 0;
    for (final b in QuranData.juzBoundaries) {
      int totalInJuz = 0;
      int memInJuz = 0;
      bool juzNeedsRev = false;

      for (int s = b.startSurah; s <= b.endSurah; s++) {
        final info = QuranData.getSurah(s);
        final from = (s == b.startSurah) ? b.startAyah : 1;
        final to = (s == b.endSurah) ? b.endAyah : info.ayahCount;
        final memSet = memorizedSetBySurah[s] ?? {};
        for (int a = from; a <= to; a++) {
          totalInJuz++;
          if (memSet.contains(a)) memInJuz++;
        }
        if (reviewFlaggedSurahs.contains(s)) juzNeedsRev = true;
      }

      if (memInJuz >= totalInJuz && totalInJuz > 0) completedJuz++;
      juzList.add(JuzProgress(
        juzNumber: b.juzNumber,
        totalAyahs: totalInJuz,
        memorizedAyahs: memInJuz,
        needsReview: juzNeedsRev,
      ));
    }

    return QuranAchievementSummary(
      surahProgressList: surahList,
      juzProgressList: juzList,
      totalMemorizedAyahs: totalMemAyahs,
      completedSurahsCount: completedCount,
      inProgressSurahsCount: inProgressCount,
      consolidationSurahsCount: consolidationCount,
      needsReviewSurahsCount: needsReviewCount,
      notStartedSurahsCount: notStartedCount,
      completedJuzCount: completedJuz,
    );
  }
}
