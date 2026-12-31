import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:rafeeq_al_quran/core/constants/app_constants.dart';
import 'package:rafeeq_al_quran/core/data/quran_data.dart';
import 'package:rafeeq_al_quran/core/utils/date_utils.dart';
import 'package:rafeeq_al_quran/core/utils/phone_utils.dart';
import 'package:rafeeq_al_quran/database/app_database.dart';
import 'package:rafeeq_al_quran/services/app_repository.dart';
import 'package:rafeeq_al_quran/services/quran_progress_service.dart';
import 'package:rafeeq_al_quran/services/security_service.dart';
import 'package:rafeeq_al_quran/services/whatsapp_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory tempDir;
  late String dbPath;
  late Database db;
  late AppRepository repo;

  setUp(() async {
    AppDateUtils.init();
    tempDir = await Directory.systemTemp.createTemp('rafeeq_test_');
    dbPath = p.join(tempDir.path, 'test_rafeeq.db');
    db = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (d) async => d.execute('PRAGMA foreign_keys = ON'),
        onCreate: (d, _) async => AppDatabase.createSchema(d),
      ),
    );
    AppDatabase.instance.attachTestDatabase(db);
    repo = AppRepository(database: AppDatabase.instance);
  });

  tearDown(() async {
    await AppDatabase.instance.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('Quran metadata integrity: 114 surahs, 6236 ayahs, 30 juz exact sum', () {
    expect(QuranData.surahs.length, 114);
    final totalAyahs = QuranData.surahs.fold<int>(0, (s, x) => s + x.ayahCount);
    expect(totalAyahs, 6236);
    int juzSum = 0;
    for (int j = 1; j <= 30; j++) {
      juzSum += QuranData.getTotalAyahsInJuz(j);
    }
    expect(juzSum, 6236);
  });

  test('Full 15 acceptance scenarios end-to-end', () async {
    // 1. Create initial Admin
    expect(await repo.hasAnyAdmin(), isFalse);
    final admin = await repo.createInitialAdmin(
      fullName: 'محمد الدوشي',
      username: 'admin',
      password: 'StrongPassword123',
      phone: '01000000001',
    );
    expect(await repo.hasAnyAdmin(), isTrue);
    final authAdmin = await repo.authenticate('admin', 'StrongPassword123');
    expect(authAdmin, isNotNull);
    expect(authAdmin!.isAdmin, isTrue);
    expect(await repo.authenticate('admin', 'wrong'), isNull);

    // 2. Add two Teachers
    final teacher1 = await repo.createTeacher(
      actor: admin,
      fullName: 'الشيخ أحمد',
      username: 'ahmed',
      password: 'Teacher1Password',
      phone: '01111111111',
      specialization: 'حفص عن عاصم',
    );
    final teacher2 = await repo.createTeacher(
      actor: admin,
      fullName: 'الشيخ محمود',
      username: 'mahmoud',
      password: 'Teacher2Password',
      phone: '01222222222',
    );
    final t1User = (await repo.authenticate('ahmed', 'Teacher1Password'))!;
    final t2User = (await repo.authenticate('mahmoud', 'Teacher2Password'))!;

    // 3. Create groups & verify conflict detection
    final group1 = await repo.createGroup(
      actor: admin,
      name: 'حلقة النور للأطفال',
      code: 'NUR-01',
      teacherId: teacher1.id,
      groupType: AppConstants.typeChild,
      educationLevel: 'جزء عمّ',
      daysOfWeek: [6, 1, 3],
      startTime: '17:00',
      endTime: '18:00',
      meetingLink: 'https://meet.google.com/abc-defg-hij',
    );
    final conflicts = await repo.detectTeacherConflicts(
      teacherId: teacher1.id,
      daysOfWeek: [6],
      startTime: '17:30',
      endTime: '18:30',
    );
    expect(conflicts, isNotEmpty);

    final group2 = await repo.createGroup(
      actor: admin,
      name: 'حلقة الإتقان للكبار',
      code: 'ITQ-02',
      teacherId: teacher2.id,
      groupType: AppConstants.typeAdult,
      educationLevel: 'متوسط',
      daysOfWeek: [7, 2, 4],
      startTime: '20:00',
      endTime: '21:00',
    );

    // 4. Add a child and an adult student
    final child = await repo.createStudent(
      actor: admin,
      actorTeacherId: null,
      fullName: 'يوسف علي',
      age: 9,
      phone: '',
      parentName: 'علي حسن',
      parentPhone: '01099887766',
      studentType: AppConstants.typeChild,
      teacherId: teacher1.id,
      groupId: group1.id,
      memorizationLevel: AppConstants.memorizationLevels.first,
      tajweedLevel: AppConstants.tajweedLevels.first,
    );
    final adult = await repo.createStudent(
      actor: admin,
      actorTeacherId: null,
      fullName: 'خالد إبراهيم',
      age: 29,
      phone: '01511223344',
      studentType: AppConstants.typeAdult,
      teacherId: teacher1.id,
      groupId: group1.id,
      memorizationLevel: AppConstants.memorizationLevels[2],
      tajweedLevel: AppConstants.tajweedLevels[2],
    );
    expect(child.parentId, isNotNull);
    expect(adult.studentType, AppConstants.typeAdult);

    // 5. Mark attendance
    final session = await repo.getOrCreateTodaySession(
      actor: t1User,
      actorTeacherId: teacher1.id,
      group: group1,
    );
    await repo.markAttendance(
      actor: t1User,
      actorTeacherId: teacher1.id,
      sessionId: session.id,
      groupId: group1.id,
      studentId: child.id,
      teacherId: teacher1.id,
      status: AppConstants.attPresent,
    );
    await repo.markAttendance(
      actor: t1User,
      actorTeacherId: teacher1.id,
      sessionId: session.id,
      groupId: group1.id,
      studentId: adult.id,
      teacherId: teacher1.id,
      status: AppConstants.attLate,
    );
    final attMap = await repo.getAttendanceForSession(session.id);
    expect(attMap[child.id]?.status, AppConstants.attPresent);
    expect(attMap[adult.id]?.status, AppConstants.attLate);

    // 6. Record partial memorization & verify surah is NOT falsely marked complete!
    await repo.addMemorizationRecord(
      actor: t1User,
      actorTeacherId: teacher1.id,
      studentId: child.id,
      groupId: group1.id,
      sessionId: session.id,
      surahNumber: 78, // النبأ (40 آية)
      ayahFrom: 1,
      ayahTo: 20,
      score: 9.5,
      masteryLevel: AppConstants.masteryMastered,
      notes: 'تلاوة ممتازة',
    );
    var progress = await repo.getStudentQuranProgress(
      actor: t1User,
      actorTeacherId: teacher1.id,
      studentId: child.id,
    );
    final nabaPartial = progress.surahProgressList[77];
    expect(nabaPartial.memorizedCount, 20);
    expect(nabaPartial.isFullyMemorized, isFalse);
    expect(nabaPartial.status, AppConstants.masteryInProgress);

    // Complete remaining ayahs of النبأ -> now MUST be marked mastered!
    await repo.addMemorizationRecord(
      actor: t1User,
      actorTeacherId: teacher1.id,
      studentId: child.id,
      groupId: group1.id,
      sessionId: session.id,
      surahNumber: 78,
      ayahFrom: 21,
      ayahTo: 40,
      score: 9.0,
      masteryLevel: AppConstants.masteryMastered,
    );
    progress = await repo.getStudentQuranProgress(
      actor: t1User,
      actorTeacherId: teacher1.id,
      studentId: child.id,
    );
    final nabaFull = progress.surahProgressList[77];
    expect(nabaFull.memorizedCount, 40);
    expect(nabaFull.isFullyMemorized, isTrue);
    expect(nabaFull.status, AppConstants.masteryMastered);

    // 7 & 8. Record revision needing intensive review -> map turns RED!
    await repo.addRevisionRecord(
      actor: t1User,
      actorTeacherId: teacher1.id,
      studentId: child.id,
      groupId: group1.id,
      sessionId: session.id,
      surahNumber: 78,
      ayahFrom: 1,
      ayahTo: 40,
      score: 5.0,
      weakPoints: 'أحكام الميم الساكنة',
      needsIntensiveReview: true,
    );
    progress = await repo.getStudentQuranProgress(
      actor: t1User,
      actorTeacherId: teacher1.id,
      studentId: child.id,
    );
    expect(progress.surahProgressList[77].status, AppConstants.masteryNeedsReview);

    // Evaluation & Assignment
    await repo.addAssessment(
      actor: t1User,
      actorTeacherId: teacher1.id,
      studentId: child.id,
      groupId: group1.id,
      sessionId: session.id,
      memorizationQuality: 5,
      revisionMastery: 3,
      tajweedRules: 4,
      articulationPoints: 4,
      focus: 5,
      commitment: 5,
      interaction: 5,
    );
    await repo.createAssignment(
      actor: t1User,
      actorTeacherId: teacher1.id,
      title: 'مراجعة سورة النبأ',
      details: 'إعادة الآيات 1-40 مرتين',
      assignmentType: AppConstants.assignRevision,
      scope: 'student',
      studentId: child.id,
      groupId: group1.id,
      teacherId: teacher1.id,
      dueDate: AppDateUtils.todayIso(),
    );

    // 9. Generate Monthly Report
    final now = AppDateUtils.nowCairo();
    final report = await repo.generateAndSaveMonthlyReport(
      actor: t1User,
      actorTeacherId: teacher1.id,
      studentId: child.id,
      year: now.year,
      month: now.month,
    );
    expect(report.newMemAyahs, 40);
    expect(report.revisionAyahs, 40);
    expect(report.commitmentRate, 100.0);

    // 10. WhatsApp template substitution & Egyptian phone normalization
    expect(PhoneUtils.normalizeForWhatsApp('01099887766'), '201099887766');
    final waText = WhatsAppService.renderTemplate(
      WhatsAppService.templates.first.body,
      {
        'اسم الطالب': child.fullName,
        'اسم المحفظ': teacher1.fullName,
        'موعد الحلقة': '5:00 م',
        'رابط الاجتماع': group1.meetingLink!,
      },
    );
    expect(waText, contains('يوسف علي'));
    expect(waText, contains('الشيخ أحمد'));
    expect(waText, contains('meet.google.com'));

    // 12. RBAC Isolation: teacher2 CANNOT access child belonging to teacher1!
    expect(
      () => repo.getStudentById(
        actor: t2User,
        actorTeacherId: teacher2.id,
        studentId: child.id,
      ),
      throwsA(isA<UnauthorizedAccessException>()),
    );
    expect(
      (await repo.getStudents(actor: t2User, actorTeacherId: teacher2.id)),
      isEmpty,
    );

    // 11. Transfer child to teacher2 / group2 -> ALL history MUST remain intact!
    await repo.transferStudent(
      actor: admin,
      studentId: child.id,
      newGroupId: group2.id,
      newTeacherId: teacher2.id,
      reason: 'ملاءمة الموعد',
    );
    final transferred = await repo.getStudentById(
      actor: t2User,
      actorTeacherId: teacher2.id,
      studentId: child.id,
    );
    expect(transferred?.currentTeacherId, teacher2.id);
    final hist = await repo.getStudentTransferHistory(
      actor: admin,
      actorTeacherId: null,
      studentId: child.id,
    );
    expect(hist.length, 2);
    final memAfterTransfer = await repo.getStudentMemorizationRecords(
      actor: t2User,
      actorTeacherId: teacher2.id,
      studentId: child.id,
    );
    expect(memAfterTransfer.length, 2); // ZERO history lost!

    // 14. SyncQueue populated offline
    expect(await repo.getPendingSyncCount(), greaterThan(0));

    // 15. Backup JSON export & full restore
    final backupJson = await AppDatabase.instance.exportBackupJson();
    expect(backupJson, contains('يوسف علي'));
    await db.delete('MemorizationRecords');
    expect((await db.query('MemorizationRecords')).length, 0);
    final restoredCount = await AppDatabase.instance.restoreBackupJson(backupJson);
    expect(restoredCount, greaterThan(10));
    expect((await db.query('MemorizationRecords')).length, 2);

    // 13. Close & reopen DB -> verify persistence!
    await AppDatabase.instance.close();
    final reopened = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(version: 1),
    );
    AppDatabase.instance.attachTestDatabase(reopened);
    final repo2 = AppRepository(database: AppDatabase.instance);
    expect(await repo2.hasAnyAdmin(), isTrue);
    final persisted = await repo2.getStudentById(
      actor: admin,
      actorTeacherId: null,
      studentId: child.id,
    );
    expect(persisted?.fullName, 'يوسف علي');
    expect(persisted?.memorizedAyahsCount, 40);

    // Deactivating teacher prevents login without deleting data
    await repo2.setTeacherActive(actor: admin, teacherId: teacher1.id, isActive: false);
    expect(
      () => repo2.authenticate('ahmed', 'Teacher1Password'),
      throwsA(isA<UnauthorizedAccessException>()),
    );
  });

  test('Africa/Cairo timezone initializes with valid DST offset', () {
    final label = AppDateUtils.currentCairoOffsetLabel();
    expect(label, contains('توقيت القاهرة'));
    expect(label, contains('UTC+'));
  });
}
