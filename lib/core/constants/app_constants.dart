class AppConstants {
  AppConstants._();

  static const String appName = 'رفيق القرآن';
  static const String appSubtitle = 'إدارة حلقات تحفيظ القرآن الكريم عن بُعد';
  static const String defaultTimezone = 'Africa/Cairo';
  static const String dbName = 'rafeeq_al_quran.db';
  static const int dbVersion = 1;

  // Roles
  static const String roleAdmin = 'admin';
  static const String roleTeacher = 'teacher';
  static const String roleParent = 'parent';

  // Student / Group Types
  static const String typeChild = 'child';
  static const String typeAdult = 'adult';

  // Group Status
  static const String groupActive = 'active';
  static const String groupPaused = 'paused';
  static const String groupArchived = 'archived';

  // Session Status
  static const String sessionScheduled = 'scheduled';
  static const String sessionCompleted = 'completed';
  static const String sessionPostponed = 'postponed';
  static const String sessionCancelled = 'cancelled';

  // Attendance Status
  static const String attPresent = 'present';
  static const String attAbsentExcused = 'absent_excused';
  static const String attAbsentUnexcused = 'absent_unexcused';
  static const String attLate = 'late';

  // Mastery / Quran Map Status
  static const String masteryMastered = 'mastered'; // أخضر: حفظ متقن
  static const String masteryNeedsConsolidation = 'needs_consolidation'; // أصفر: يحتاج إلى تثبيت
  static const String masteryInProgress = 'in_progress'; // أزرق: حفظ جارٍ
  static const String masteryNotStarted = 'not_started'; // رمادي: لم يبدأ بعد
  static const String masteryNeedsReview = 'needs_review'; // أحمر: مراجعة مكثفة

  // Assignment Types
  static const String assignNewMem = 'new_memorization';
  static const String assignRevision = 'revision';
  static const String assignTajweedRule = 'tajweed_rule';
  static const String assignListen = 'listen_recitation';
  static const String assignArticulation = 'articulation_practice';

  // Assignment Status
  static const String assignNotStarted = 'not_started';
  static const String assignInProgress = 'in_progress';
  static const String assignCompleted = 'completed';
  static const String assignLate = 'late';

  // Levels
  static const List<String> memorizationLevels = [
    'مبتدئ (جزء عمّ)',
    'تأسيسي (1 - 3 أجزاء)',
    'متوسط (4 - 10 أجزاء)',
    'متقدم (11 - 20 جزءًا)',
    'خاتم / حافظ',
  ];

  static const List<String> tajweedLevels = [
    'مبتدئ (نور البيان / القاعدة)',
    'أساسيات (النون والميم الساكنتين)',
    'متوسط (المدود والصفات)',
    'متقدم (المخارج والوقف والابتداء)',
    'متقن / مجاز',
  ];

  static String roleLabel(String role) {
    switch (role) {
      case roleAdmin:
        return 'مدير النظام';
      case roleTeacher:
        return 'محفظ';
      case roleParent:
        return 'ولي أمر';
      default:
        return role;
    }
  }

  static String typeLabel(String type) {
    return type == typeChild ? 'أطفال' : 'كبار';
  }

  static String studentTypeLabel(String type) {
    return type == typeChild ? 'طفل' : 'بالغ';
  }

  static String groupStatusLabel(String status) {
    switch (status) {
      case groupActive:
        return 'نشطة';
      case groupPaused:
        return 'متوقفة مؤقتًا';
      case groupArchived:
        return 'مؤرشفة';
      default:
        return status;
    }
  }

  static String sessionStatusLabel(String status) {
    switch (status) {
      case sessionScheduled:
        return 'مجدولة';
      case sessionCompleted:
        return 'منتهية';
      case sessionPostponed:
        return 'مؤجلة';
      case sessionCancelled:
        return 'ملغاة';
      default:
        return status;
    }
  }

  static String attendanceLabel(String status) {
    switch (status) {
      case attPresent:
        return 'حاضر';
      case attAbsentExcused:
        return 'غائب بعذر';
      case attAbsentUnexcused:
        return 'غائب بدون عذر';
      case attLate:
        return 'متأخر';
      default:
        return status;
    }
  }

  static String masteryLabel(String mastery) {
    switch (mastery) {
      case masteryMastered:
        return 'حفظ متقن';
      case masteryNeedsConsolidation:
        return 'يحتاج إلى تثبيت';
      case masteryInProgress:
        return 'حفظ جارٍ';
      case masteryNeedsReview:
        return 'مراجعة مكثفة';
      case masteryNotStarted:
      default:
        return 'لم يبدأ بعد';
    }
  }

  static String assignmentTypeLabel(String type) {
    switch (type) {
      case assignNewMem:
        return 'حفظ جديد';
      case assignRevision:
        return 'مراجعة';
      case assignTajweedRule:
        return 'تطبيق حكم تجويد';
      case assignListen:
        return 'الاستماع لتلاوة';
      case assignArticulation:
        return 'تدريب على مخارج الحروف';
      default:
        return type;
    }
  }

  static String assignmentStatusLabel(String status) {
    switch (status) {
      case assignNotStarted:
        return 'لم يبدأ';
      case assignInProgress:
        return 'قيد التنفيذ';
      case assignCompleted:
        return 'مكتمل';
      case assignLate:
        return 'متأخر';
      default:
        return status;
    }
  }

  static const List<String> arabicWeekDays = [
    '', // 0 unused (DateTime.weekday is 1=Mon..7=Sun)
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  /// Preferred Arabic display order starting with Saturday
  static const List<int> orderedWeekDays = [6, 7, 1, 2, 3, 4, 5];

  static String dayName(int weekday) {
    if (weekday >= 1 && weekday <= 7) {
      return arabicWeekDays[weekday];
    }
    return '';
  }

  static const List<String> arabicMonths = [
    '',
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static String monthName(int month) {
    if (month >= 1 && month <= 12) return arabicMonths[month];
    return '';
  }
}
