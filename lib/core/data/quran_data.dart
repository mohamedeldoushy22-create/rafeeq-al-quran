/// Complete authentic metadata for all 114 Surahs of the Holy Quran (Hafs 'an Asim)
/// and the 30 Juz boundaries for accurate ayah-level progress calculation.
class SurahInfo {
  final int number;
  final String name;
  final int ayahCount;
  final bool isMeccan;
  final int startJuz;

  const SurahInfo({
    required this.number,
    required this.name,
    required this.ayahCount,
    required this.isMeccan,
    required this.startJuz,
  });

  String get revelationLabel => isMeccan ? 'مكية' : 'مدنية';
}

class JuzBoundary {
  final int juzNumber;
  final int startSurah;
  final int startAyah;
  final int endSurah;
  final int endAyah;

  const JuzBoundary({
    required this.juzNumber,
    required this.startSurah,
    required this.startAyah,
    required this.endSurah,
    required this.endAyah,
  });
}

class QuranData {
  QuranData._();

  static const int totalSurahs = 114;
  static const int totalAyahs = 6236;
  static const int totalJuz = 30;

  static const List<SurahInfo> surahs = [
    SurahInfo(number: 1, name: 'الفاتحة', ayahCount: 7, isMeccan: true, startJuz: 1),
    SurahInfo(number: 2, name: 'البقرة', ayahCount: 286, isMeccan: false, startJuz: 1),
    SurahInfo(number: 3, name: 'آل عمران', ayahCount: 200, isMeccan: false, startJuz: 3),
    SurahInfo(number: 4, name: 'النساء', ayahCount: 176, isMeccan: false, startJuz: 4),
    SurahInfo(number: 5, name: 'المائدة', ayahCount: 120, isMeccan: false, startJuz: 6),
    SurahInfo(number: 6, name: 'الأنعام', ayahCount: 165, isMeccan: true, startJuz: 7),
    SurahInfo(number: 7, name: 'الأعراف', ayahCount: 206, isMeccan: true, startJuz: 8),
    SurahInfo(number: 8, name: 'الأنفال', ayahCount: 75, isMeccan: false, startJuz: 9),
    SurahInfo(number: 9, name: 'التوبة', ayahCount: 129, isMeccan: false, startJuz: 10),
    SurahInfo(number: 10, name: 'يونس', ayahCount: 109, isMeccan: true, startJuz: 11),
    SurahInfo(number: 11, name: 'هود', ayahCount: 123, isMeccan: true, startJuz: 11),
    SurahInfo(number: 12, name: 'يوسف', ayahCount: 111, isMeccan: true, startJuz: 12),
    SurahInfo(number: 13, name: 'الرعد', ayahCount: 43, isMeccan: false, startJuz: 13),
    SurahInfo(number: 14, name: 'إبراهيم', ayahCount: 52, isMeccan: true, startJuz: 13),
    SurahInfo(number: 15, name: 'الحجر', ayahCount: 99, isMeccan: true, startJuz: 14),
    SurahInfo(number: 16, name: 'النحل', ayahCount: 128, isMeccan: true, startJuz: 14),
    SurahInfo(number: 17, name: 'الإسراء', ayahCount: 111, isMeccan: true, startJuz: 15),
    SurahInfo(number: 18, name: 'الكهف', ayahCount: 110, isMeccan: true, startJuz: 15),
    SurahInfo(number: 19, name: 'مريم', ayahCount: 98, isMeccan: true, startJuz: 16),
    SurahInfo(number: 20, name: 'طه', ayahCount: 135, isMeccan: true, startJuz: 16),
    SurahInfo(number: 21, name: 'الأنبياء', ayahCount: 112, isMeccan: true, startJuz: 17),
    SurahInfo(number: 22, name: 'الحج', ayahCount: 78, isMeccan: false, startJuz: 17),
    SurahInfo(number: 23, name: 'المؤمنون', ayahCount: 118, isMeccan: true, startJuz: 18),
    SurahInfo(number: 24, name: 'النور', ayahCount: 64, isMeccan: false, startJuz: 18),
    SurahInfo(number: 25, name: 'الفرقان', ayahCount: 77, isMeccan: true, startJuz: 18),
    SurahInfo(number: 26, name: 'الشعراء', ayahCount: 227, isMeccan: true, startJuz: 19),
    SurahInfo(number: 27, name: 'النمل', ayahCount: 93, isMeccan: true, startJuz: 19),
    SurahInfo(number: 28, name: 'القصص', ayahCount: 88, isMeccan: true, startJuz: 20),
    SurahInfo(number: 29, name: 'العنكبوت', ayahCount: 69, isMeccan: true, startJuz: 20),
    SurahInfo(number: 30, name: 'الروم', ayahCount: 60, isMeccan: true, startJuz: 21),
    SurahInfo(number: 31, name: 'لقمان', ayahCount: 34, isMeccan: true, startJuz: 21),
    SurahInfo(number: 32, name: 'السجدة', ayahCount: 30, isMeccan: true, startJuz: 21),
    SurahInfo(number: 33, name: 'الأحزاب', ayahCount: 73, isMeccan: false, startJuz: 21),
    SurahInfo(number: 34, name: 'سبأ', ayahCount: 54, isMeccan: true, startJuz: 22),
    SurahInfo(number: 35, name: 'فاطر', ayahCount: 45, isMeccan: true, startJuz: 22),
    SurahInfo(number: 36, name: 'يس', ayahCount: 83, isMeccan: true, startJuz: 22),
    SurahInfo(number: 37, name: 'الصافات', ayahCount: 182, isMeccan: true, startJuz: 23),
    SurahInfo(number: 38, name: 'ص', ayahCount: 88, isMeccan: true, startJuz: 23),
    SurahInfo(number: 39, name: 'الزمر', ayahCount: 75, isMeccan: true, startJuz: 23),
    SurahInfo(number: 40, name: 'غافر', ayahCount: 85, isMeccan: true, startJuz: 24),
    SurahInfo(number: 41, name: 'فصلت', ayahCount: 54, isMeccan: true, startJuz: 24),
    SurahInfo(number: 42, name: 'الشورى', ayahCount: 53, isMeccan: true, startJuz: 25),
    SurahInfo(number: 43, name: 'الزخرف', ayahCount: 89, isMeccan: true, startJuz: 25),
    SurahInfo(number: 44, name: 'الدخان', ayahCount: 59, isMeccan: true, startJuz: 25),
    SurahInfo(number: 45, name: 'الجاثية', ayahCount: 37, isMeccan: true, startJuz: 25),
    SurahInfo(number: 46, name: 'الأحقاف', ayahCount: 35, isMeccan: true, startJuz: 26),
    SurahInfo(number: 47, name: 'محمد', ayahCount: 38, isMeccan: false, startJuz: 26),
    SurahInfo(number: 48, name: 'الفتح', ayahCount: 29, isMeccan: false, startJuz: 26),
    SurahInfo(number: 49, name: 'الحجرات', ayahCount: 18, isMeccan: false, startJuz: 26),
    SurahInfo(number: 50, name: 'ق', ayahCount: 45, isMeccan: true, startJuz: 26),
    SurahInfo(number: 51, name: 'الذاريات', ayahCount: 60, isMeccan: true, startJuz: 26),
    SurahInfo(number: 52, name: 'الطور', ayahCount: 49, isMeccan: true, startJuz: 27),
    SurahInfo(number: 53, name: 'النجم', ayahCount: 62, isMeccan: true, startJuz: 27),
    SurahInfo(number: 54, name: 'القمر', ayahCount: 55, isMeccan: true, startJuz: 27),
    SurahInfo(number: 55, name: 'الرحمن', ayahCount: 78, isMeccan: false, startJuz: 27),
    SurahInfo(number: 56, name: 'الواقعة', ayahCount: 96, isMeccan: true, startJuz: 27),
    SurahInfo(number: 57, name: 'الحديد', ayahCount: 29, isMeccan: false, startJuz: 27),
    SurahInfo(number: 58, name: 'المجادلة', ayahCount: 22, isMeccan: false, startJuz: 28),
    SurahInfo(number: 59, name: 'الحشر', ayahCount: 24, isMeccan: false, startJuz: 28),
    SurahInfo(number: 60, name: 'الممتحنة', ayahCount: 13, isMeccan: false, startJuz: 28),
    SurahInfo(number: 61, name: 'الصف', ayahCount: 14, isMeccan: false, startJuz: 28),
    SurahInfo(number: 62, name: 'الجمعة', ayahCount: 11, isMeccan: false, startJuz: 28),
    SurahInfo(number: 63, name: 'المنافقون', ayahCount: 11, isMeccan: false, startJuz: 28),
    SurahInfo(number: 64, name: 'التغابن', ayahCount: 18, isMeccan: false, startJuz: 28),
    SurahInfo(number: 65, name: 'الطلاق', ayahCount: 12, isMeccan: false, startJuz: 28),
    SurahInfo(number: 66, name: 'التحريم', ayahCount: 12, isMeccan: false, startJuz: 28),
    SurahInfo(number: 67, name: 'الملك', ayahCount: 30, isMeccan: true, startJuz: 29),
    SurahInfo(number: 68, name: 'القلم', ayahCount: 52, isMeccan: true, startJuz: 29),
    SurahInfo(number: 69, name: 'الحاقة', ayahCount: 52, isMeccan: true, startJuz: 29),
    SurahInfo(number: 70, name: 'المعارج', ayahCount: 44, isMeccan: true, startJuz: 29),
    SurahInfo(number: 71, name: 'نوح', ayahCount: 28, isMeccan: true, startJuz: 29),
    SurahInfo(number: 72, name: 'الجن', ayahCount: 28, isMeccan: true, startJuz: 29),
    SurahInfo(number: 73, name: 'المزمل', ayahCount: 20, isMeccan: true, startJuz: 29),
    SurahInfo(number: 74, name: 'المدثر', ayahCount: 56, isMeccan: true, startJuz: 29),
    SurahInfo(number: 75, name: 'القيامة', ayahCount: 40, isMeccan: true, startJuz: 29),
    SurahInfo(number: 76, name: 'الإنسان', ayahCount: 31, isMeccan: false, startJuz: 29),
    SurahInfo(number: 77, name: 'المرسلات', ayahCount: 50, isMeccan: true, startJuz: 29),
    SurahInfo(number: 78, name: 'النبأ', ayahCount: 40, isMeccan: true, startJuz: 30),
    SurahInfo(number: 79, name: 'النازعات', ayahCount: 46, isMeccan: true, startJuz: 30),
    SurahInfo(number: 80, name: 'عبس', ayahCount: 42, isMeccan: true, startJuz: 30),
    SurahInfo(number: 81, name: 'التكوير', ayahCount: 29, isMeccan: true, startJuz: 30),
    SurahInfo(number: 82, name: 'الانفطار', ayahCount: 19, isMeccan: true, startJuz: 30),
    SurahInfo(number: 83, name: 'المطففين', ayahCount: 36, isMeccan: true, startJuz: 30),
    SurahInfo(number: 84, name: 'الانشقاق', ayahCount: 25, isMeccan: true, startJuz: 30),
    SurahInfo(number: 85, name: 'البروج', ayahCount: 22, isMeccan: true, startJuz: 30),
    SurahInfo(number: 86, name: 'الطارق', ayahCount: 17, isMeccan: true, startJuz: 30),
    SurahInfo(number: 87, name: 'الأعلى', ayahCount: 19, isMeccan: true, startJuz: 30),
    SurahInfo(number: 88, name: 'الغاشية', ayahCount: 26, isMeccan: true, startJuz: 30),
    SurahInfo(number: 89, name: 'الفجر', ayahCount: 30, isMeccan: true, startJuz: 30),
    SurahInfo(number: 90, name: 'البلد', ayahCount: 20, isMeccan: true, startJuz: 30),
    SurahInfo(number: 91, name: 'الشمس', ayahCount: 15, isMeccan: true, startJuz: 30),
    SurahInfo(number: 92, name: 'الليل', ayahCount: 21, isMeccan: true, startJuz: 30),
    SurahInfo(number: 93, name: 'الضحى', ayahCount: 11, isMeccan: true, startJuz: 30),
    SurahInfo(number: 94, name: 'الشرح', ayahCount: 8, isMeccan: true, startJuz: 30),
    SurahInfo(number: 95, name: 'التين', ayahCount: 8, isMeccan: true, startJuz: 30),
    SurahInfo(number: 96, name: 'العلق', ayahCount: 19, isMeccan: true, startJuz: 30),
    SurahInfo(number: 97, name: 'القدر', ayahCount: 5, isMeccan: true, startJuz: 30),
    SurahInfo(number: 98, name: 'البينة', ayahCount: 8, isMeccan: false, startJuz: 30),
    SurahInfo(number: 99, name: 'الزلزلة', ayahCount: 8, isMeccan: false, startJuz: 30),
    SurahInfo(number: 100, name: 'العاديات', ayahCount: 11, isMeccan: true, startJuz: 30),
    SurahInfo(number: 101, name: 'القارعة', ayahCount: 11, isMeccan: true, startJuz: 30),
    SurahInfo(number: 102, name: 'التكاثر', ayahCount: 8, isMeccan: true, startJuz: 30),
    SurahInfo(number: 103, name: 'العصر', ayahCount: 3, isMeccan: true, startJuz: 30),
    SurahInfo(number: 104, name: 'الهمزة', ayahCount: 9, isMeccan: true, startJuz: 30),
    SurahInfo(number: 105, name: 'الفيل', ayahCount: 5, isMeccan: true, startJuz: 30),
    SurahInfo(number: 106, name: 'قريش', ayahCount: 4, isMeccan: true, startJuz: 30),
    SurahInfo(number: 107, name: 'الماعون', ayahCount: 7, isMeccan: true, startJuz: 30),
    SurahInfo(number: 108, name: 'الكوثر', ayahCount: 3, isMeccan: true, startJuz: 30),
    SurahInfo(number: 109, name: 'الكافرون', ayahCount: 6, isMeccan: true, startJuz: 30),
    SurahInfo(number: 110, name: 'النصر', ayahCount: 3, isMeccan: false, startJuz: 30),
    SurahInfo(number: 111, name: 'المسد', ayahCount: 5, isMeccan: true, startJuz: 30),
    SurahInfo(number: 112, name: 'الإخلاص', ayahCount: 4, isMeccan: true, startJuz: 30),
    SurahInfo(number: 113, name: 'الفلق', ayahCount: 5, isMeccan: true, startJuz: 30),
    SurahInfo(number: 114, name: 'الناس', ayahCount: 6, isMeccan: true, startJuz: 30),
  ];

  static const List<JuzBoundary> juzBoundaries = [
    JuzBoundary(juzNumber: 1, startSurah: 1, startAyah: 1, endSurah: 2, endAyah: 141),
    JuzBoundary(juzNumber: 2, startSurah: 2, startAyah: 142, endSurah: 2, endAyah: 252),
    JuzBoundary(juzNumber: 3, startSurah: 2, startAyah: 253, endSurah: 3, endAyah: 92),
    JuzBoundary(juzNumber: 4, startSurah: 3, startAyah: 93, endSurah: 4, endAyah: 23),
    JuzBoundary(juzNumber: 5, startSurah: 4, startAyah: 24, endSurah: 4, endAyah: 147),
    JuzBoundary(juzNumber: 6, startSurah: 4, startAyah: 148, endSurah: 5, endAyah: 81),
    JuzBoundary(juzNumber: 7, startSurah: 5, startAyah: 82, endSurah: 6, endAyah: 110),
    JuzBoundary(juzNumber: 8, startSurah: 6, startAyah: 111, endSurah: 7, endAyah: 87),
    JuzBoundary(juzNumber: 9, startSurah: 7, startAyah: 88, endSurah: 8, endAyah: 40),
    JuzBoundary(juzNumber: 10, startSurah: 8, startAyah: 41, endSurah: 9, endAyah: 92),
    JuzBoundary(juzNumber: 11, startSurah: 9, startAyah: 93, endSurah: 11, endAyah: 5),
    JuzBoundary(juzNumber: 12, startSurah: 11, startAyah: 6, endSurah: 12, endAyah: 52),
    JuzBoundary(juzNumber: 13, startSurah: 12, startAyah: 53, endSurah: 14, endAyah: 52),
    JuzBoundary(juzNumber: 14, startSurah: 15, startAyah: 1, endSurah: 16, endAyah: 128),
    JuzBoundary(juzNumber: 15, startSurah: 17, startAyah: 1, endSurah: 18, endAyah: 74),
    JuzBoundary(juzNumber: 16, startSurah: 18, startAyah: 75, endSurah: 20, endAyah: 135),
    JuzBoundary(juzNumber: 17, startSurah: 21, startAyah: 1, endSurah: 22, endAyah: 78),
    JuzBoundary(juzNumber: 18, startSurah: 23, startAyah: 1, endSurah: 25, endAyah: 20),
    JuzBoundary(juzNumber: 19, startSurah: 25, startAyah: 21, endSurah: 27, endAyah: 55),
    JuzBoundary(juzNumber: 20, startSurah: 27, startAyah: 56, endSurah: 29, endAyah: 45),
    JuzBoundary(juzNumber: 21, startSurah: 29, startAyah: 46, endSurah: 33, endAyah: 30),
    JuzBoundary(juzNumber: 22, startSurah: 33, startAyah: 31, endSurah: 36, endAyah: 27),
    JuzBoundary(juzNumber: 23, startSurah: 36, startAyah: 28, endSurah: 39, endAyah: 31),
    JuzBoundary(juzNumber: 24, startSurah: 39, startAyah: 32, endSurah: 41, endAyah: 46),
    JuzBoundary(juzNumber: 25, startSurah: 41, startAyah: 47, endSurah: 45, endAyah: 37),
    JuzBoundary(juzNumber: 26, startSurah: 46, startAyah: 1, endSurah: 51, endAyah: 30),
    JuzBoundary(juzNumber: 27, startSurah: 51, startAyah: 31, endSurah: 57, endAyah: 29),
    JuzBoundary(juzNumber: 28, startSurah: 58, startAyah: 1, endSurah: 66, endAyah: 12),
    JuzBoundary(juzNumber: 29, startSurah: 67, startAyah: 1, endSurah: 77, endAyah: 50),
    JuzBoundary(juzNumber: 30, startSurah: 78, startAyah: 1, endSurah: 114, endAyah: 6),
  ];

  static SurahInfo getSurah(int number) {
    if (number < 1 || number > 114) {
      return surahs.first;
    }
    return surahs[number - 1];
  }

  static String getSurahName(int? number) {
    if (number == null || number < 1 || number > 114) return 'غير محدد';
    return surahs[number - 1].name;
  }

  static int getTotalAyahsInJuz(int juzNumber) {
    final b = juzBoundaries[juzNumber - 1];
    int total = 0;
    for (int s = b.startSurah; s <= b.endSurah; s++) {
      final info = getSurah(s);
      final from = (s == b.startSurah) ? b.startAyah : 1;
      final to = (s == b.endSurah) ? b.endAyah : info.ayahCount;
      total += (to - from + 1);
    }
    return total;
  }
}
