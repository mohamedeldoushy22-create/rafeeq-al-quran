import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../core/constants/app_constants.dart';

/// Complete offline-first SQLite database with all 17+ requested tables,
/// foreign key integrity, historical tracking on transfers, audit logging,
/// sync outbox queue, and full JSON backup/restore support.
class AppDatabase {
  AppDatabase._internal();
  static final AppDatabase instance = AppDatabase._internal();

  Database? _db;
  static const List<String> backupTables = [
    'Users',
    'Teachers',
    'Parents',
    'Students',
    'ParentStudents',
    'ParentContactLogs',
    'Groups',
    'GroupStudents',
    'Sessions',
    'Attendance',
    'MemorizationRecords',
    'RevisionRecords',
    'TajweedAssessments',
    'Assignments',
    'AssignmentSubmissions',
    'MonthlyReports',
    'Notifications',
    'AuditLogs',
    'AppSettings',
  ];

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, AppConstants.dbName);
    _db = await openDatabase(
      fullPath,
      version: AppConstants.dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async => createSchema(db),
    );
    return _db!;
  }

  /// Used for unit & integration tests (sqflite_common_ffi in-memory or temp path).
  void attachTestDatabase(Database testDb) {
    _db = testDb;
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }

  static Future<void> createSchema(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');

    // 1. Users
    await db.execute('''
      CREATE TABLE Users (
        id TEXT PRIMARY KEY,
        username TEXT NOT NULL UNIQUE,
        email TEXT,
        full_name TEXT NOT NULL,
        phone TEXT,
        password_hash TEXT NOT NULL,
        password_salt TEXT NOT NULL,
        role TEXT NOT NULL CHECK(role IN ('admin','teacher','parent')),
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        last_login_at TEXT
      )
    ''');

    // 2. Teachers
    await db.execute('''
      CREATE TABLE Teachers (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL UNIQUE,
        full_name TEXT NOT NULL,
        phone TEXT,
        email TEXT,
        specialization TEXT,
        can_add_students INTEGER NOT NULL DEFAULT 1,
        notes TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_by TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES Users(id)
      )
    ''');

    // 3. Parents
    await db.execute('''
      CREATE TABLE Parents (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        full_name TEXT NOT NULL,
        phone TEXT NOT NULL,
        notes TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_by TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES Users(id)
      )
    ''');

    // 4. Groups
    await db.execute('''
      CREATE TABLE Groups (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        code TEXT NOT NULL UNIQUE,
        teacher_id TEXT NOT NULL,
        group_type TEXT NOT NULL CHECK(group_type IN ('child','adult')),
        education_level TEXT,
        days_of_week_json TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        duration_minutes INTEGER NOT NULL DEFAULT 60,
        meeting_link TEXT,
        status TEXT NOT NULL DEFAULT 'active' CHECK(status IN ('active','paused','archived')),
        notes TEXT,
        created_by TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (teacher_id) REFERENCES Teachers(id)
      )
    ''');

    // 5. Students
    await db.execute('''
      CREATE TABLE Students (
        id TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        photo_path TEXT,
        age INTEGER NOT NULL DEFAULT 0,
        phone TEXT,
        parent_id TEXT,
        parent_name TEXT,
        parent_phone TEXT,
        student_type TEXT NOT NULL CHECK(student_type IN ('child','adult')),
        current_teacher_id TEXT,
        current_group_id TEXT,
        join_date TEXT NOT NULL,
        memorization_level TEXT NOT NULL,
        tajweed_level TEXT NOT NULL,
        last_surah_number INTEGER,
        last_ayah_number INTEGER,
        memorized_ayahs_count INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_by TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (parent_id) REFERENCES Parents(id),
        FOREIGN KEY (current_teacher_id) REFERENCES Teachers(id),
        FOREIGN KEY (current_group_id) REFERENCES Groups(id)
      )
    ''');

    // Helper: ParentStudents (many-to-many linking parent to one or more students)
    await db.execute('''
      CREATE TABLE ParentStudents (
        id TEXT PRIMARY KEY,
        parent_id TEXT NOT NULL,
        student_id TEXT NOT NULL,
        relationship TEXT,
        created_at TEXT NOT NULL,
        UNIQUE(parent_id, student_id),
        FOREIGN KEY (parent_id) REFERENCES Parents(id),
        FOREIGN KEY (student_id) REFERENCES Students(id)
      )
    ''');

    // Helper: ParentContactLogs
    await db.execute('''
      CREATE TABLE ParentContactLogs (
        id TEXT PRIMARY KEY,
        parent_id TEXT,
        student_id TEXT,
        teacher_id TEXT,
        channel TEXT NOT NULL,
        message_type TEXT NOT NULL,
        message_preview TEXT NOT NULL,
        confirmed_status TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    // 6. GroupStudents (full historical membership across transfers!)
    await db.execute('''
      CREATE TABLE GroupStudents (
        id TEXT PRIMARY KEY,
        group_id TEXT NOT NULL,
        student_id TEXT NOT NULL,
        teacher_id TEXT NOT NULL,
        joined_at TEXT NOT NULL,
        left_at TEXT,
        status TEXT NOT NULL CHECK(status IN ('active','transferred','withdrawn')),
        transfer_reason TEXT,
        created_by TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (group_id) REFERENCES Groups(id),
        FOREIGN KEY (student_id) REFERENCES Students(id),
        FOREIGN KEY (teacher_id) REFERENCES Teachers(id)
      )
    ''');

    // 7. Sessions
    await db.execute('''
      CREATE TABLE Sessions (
        id TEXT PRIMARY KEY,
        group_id TEXT NOT NULL,
        teacher_id TEXT NOT NULL,
        title TEXT,
        session_date TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        duration_minutes INTEGER NOT NULL DEFAULT 60,
        timezone TEXT NOT NULL DEFAULT 'Africa/Cairo',
        is_exceptional INTEGER NOT NULL DEFAULT 0,
        is_rescheduled INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'scheduled' CHECK(status IN ('scheduled','completed','postponed','cancelled')),
        meeting_link TEXT,
        notes TEXT,
        created_by TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (group_id) REFERENCES Groups(id),
        FOREIGN KEY (teacher_id) REFERENCES Teachers(id)
      )
    ''');

    // 8. Attendance
    await db.execute('''
      CREATE TABLE Attendance (
        id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        group_id TEXT NOT NULL,
        student_id TEXT NOT NULL,
        teacher_id TEXT NOT NULL,
        status TEXT NOT NULL CHECK(status IN ('present','absent_excused','absent_unexcused','late')),
        note TEXT,
        attendance_date TEXT NOT NULL,
        created_by TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(session_id, student_id),
        FOREIGN KEY (session_id) REFERENCES Sessions(id),
        FOREIGN KEY (group_id) REFERENCES Groups(id),
        FOREIGN KEY (student_id) REFERENCES Students(id),
        FOREIGN KEY (teacher_id) REFERENCES Teachers(id)
      )
    ''');

    // 9. MemorizationRecords (NEVER deleted on student transfer)
    await db.execute('''
      CREATE TABLE MemorizationRecords (
        id TEXT PRIMARY KEY,
        student_id TEXT NOT NULL,
        teacher_id TEXT NOT NULL,
        group_id TEXT NOT NULL,
        session_id TEXT,
        surah_number INTEGER NOT NULL CHECK(surah_number BETWEEN 1 AND 114),
        ayah_from INTEGER NOT NULL,
        ayah_to INTEGER NOT NULL,
        ayah_count INTEGER NOT NULL,
        record_date TEXT NOT NULL,
        score REAL NOT NULL DEFAULT 0,
        mistakes_count INTEGER NOT NULL DEFAULT 0,
        mastery_level TEXT NOT NULL CHECK(mastery_level IN ('mastered','needs_consolidation','in_progress','needs_review')),
        notes TEXT,
        created_by TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (student_id) REFERENCES Students(id),
        FOREIGN KEY (teacher_id) REFERENCES Teachers(id),
        FOREIGN KEY (group_id) REFERENCES Groups(id),
        FOREIGN KEY (session_id) REFERENCES Sessions(id)
      )
    ''');

    // 10. RevisionRecords (NEVER deleted on student transfer)
    await db.execute('''
      CREATE TABLE RevisionRecords (
        id TEXT PRIMARY KEY,
        student_id TEXT NOT NULL,
        teacher_id TEXT NOT NULL,
        group_id TEXT NOT NULL,
        session_id TEXT,
        surah_number INTEGER NOT NULL CHECK(surah_number BETWEEN 1 AND 114),
        ayah_from INTEGER NOT NULL,
        ayah_to INTEGER NOT NULL,
        ayah_count INTEGER NOT NULL,
        record_date TEXT NOT NULL,
        score REAL NOT NULL DEFAULT 0,
        weak_points TEXT,
        parts_to_repeat TEXT,
        needs_intensive_review INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        created_by TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (student_id) REFERENCES Students(id),
        FOREIGN KEY (teacher_id) REFERENCES Teachers(id),
        FOREIGN KEY (group_id) REFERENCES Groups(id),
        FOREIGN KEY (session_id) REFERENCES Sessions(id)
      )
    ''');

    // 11. TajweedAssessments
    await db.execute('''
      CREATE TABLE TajweedAssessments (
        id TEXT PRIMARY KEY,
        student_id TEXT NOT NULL,
        teacher_id TEXT NOT NULL,
        group_id TEXT NOT NULL,
        session_id TEXT,
        assessment_date TEXT NOT NULL,
        memorization_quality INTEGER NOT NULL CHECK(memorization_quality BETWEEN 1 AND 5),
        revision_mastery INTEGER NOT NULL CHECK(revision_mastery BETWEEN 1 AND 5),
        tajweed_rules INTEGER NOT NULL CHECK(tajweed_rules BETWEEN 1 AND 5),
        articulation_points INTEGER NOT NULL CHECK(articulation_points BETWEEN 1 AND 5),
        focus INTEGER NOT NULL CHECK(focus BETWEEN 1 AND 5),
        commitment INTEGER NOT NULL CHECK(commitment BETWEEN 1 AND 5),
        interaction INTEGER NOT NULL CHECK(interaction BETWEEN 1 AND 5),
        average_score REAL NOT NULL,
        notes TEXT,
        created_by TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (student_id) REFERENCES Students(id),
        FOREIGN KEY (teacher_id) REFERENCES Teachers(id),
        FOREIGN KEY (group_id) REFERENCES Groups(id),
        FOREIGN KEY (session_id) REFERENCES Sessions(id)
      )
    ''');

    // 12. Assignments
    await db.execute('''
      CREATE TABLE Assignments (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        details TEXT,
        assignment_type TEXT NOT NULL,
        scope TEXT NOT NULL CHECK(scope IN ('student','group')),
        student_id TEXT,
        group_id TEXT,
        teacher_id TEXT NOT NULL,
        assigned_date TEXT NOT NULL,
        due_date TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'not_started' CHECK(status IN ('not_started','in_progress','completed','late')),
        notes TEXT,
        created_by TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (student_id) REFERENCES Students(id),
        FOREIGN KEY (group_id) REFERENCES Groups(id),
        FOREIGN KEY (teacher_id) REFERENCES Teachers(id)
      )
    ''');

    // 13. AssignmentSubmissions
    await db.execute('''
      CREATE TABLE AssignmentSubmissions (
        id TEXT PRIMARY KEY,
        assignment_id TEXT NOT NULL,
        student_id TEXT NOT NULL,
        status TEXT NOT NULL CHECK(status IN ('not_started','in_progress','completed','late')),
        submitted_at TEXT,
        teacher_note TEXT,
        created_by TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(assignment_id, student_id),
        FOREIGN KEY (assignment_id) REFERENCES Assignments(id),
        FOREIGN KEY (student_id) REFERENCES Students(id)
      )
    ''');

    // 14. MonthlyReports
    await db.execute('''
      CREATE TABLE MonthlyReports (
        id TEXT PRIMARY KEY,
        student_id TEXT NOT NULL,
        teacher_id TEXT NOT NULL,
        group_id TEXT NOT NULL,
        report_year INTEGER NOT NULL,
        report_month INTEGER NOT NULL,
        total_sessions INTEGER NOT NULL DEFAULT 0,
        present_count INTEGER NOT NULL DEFAULT 0,
        absent_excused_count INTEGER NOT NULL DEFAULT 0,
        absent_unexcused_count INTEGER NOT NULL DEFAULT 0,
        late_count INTEGER NOT NULL DEFAULT 0,
        commitment_rate REAL NOT NULL DEFAULT 0,
        new_mem_ayahs INTEGER NOT NULL DEFAULT 0,
        revision_ayahs INTEGER NOT NULL DEFAULT 0,
        completed_surahs_json TEXT,
        tajweed_level TEXT,
        avg_evaluation REAL NOT NULL DEFAULT 0,
        completed_assignments INTEGER NOT NULL DEFAULT 0,
        late_assignments INTEGER NOT NULL DEFAULT 0,
        strengths TEXT,
        improvements TEXT,
        recommendations TEXT,
        is_auto_generated INTEGER NOT NULL DEFAULT 0,
        generated_at TEXT NOT NULL,
        created_by TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(student_id, report_year, report_month),
        FOREIGN KEY (student_id) REFERENCES Students(id),
        FOREIGN KEY (teacher_id) REFERENCES Teachers(id),
        FOREIGN KEY (group_id) REFERENCES Groups(id)
      )
    ''');

    // 15. Notifications
    await db.execute('''
      CREATE TABLE Notifications (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        notification_type TEXT NOT NULL,
        related_id TEXT,
        scheduled_at TEXT NOT NULL,
        is_read INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    // 16. AuditLogs
    await db.execute('''
      CREATE TABLE AuditLogs (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        user_role TEXT NOT NULL,
        action TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        summary TEXT NOT NULL,
        metadata_json TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // 17. AppSettings
    await db.execute('''
      CREATE TABLE AppSettings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        updated_by TEXT
      )
    ''');

    // Offline-first Sync Outbox Queue
    await db.execute('''
      CREATE TABLE SyncQueue (
        id TEXT PRIMARY KEY,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL CHECK(operation IN ('upsert','delete')),
        payload_json TEXT NOT NULL,
        created_at TEXT NOT NULL,
        synced_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending' CHECK(sync_status IN ('pending','synced','failed')),
        error_message TEXT
      )
    ''');

    // Helpful indexes for fast Arabic search, filtering, and dashboards
    await db.execute('CREATE INDEX idx_students_teacher ON Students(current_teacher_id)');
    await db.execute('CREATE INDEX idx_students_group ON Students(current_group_id)');
    await db.execute('CREATE INDEX idx_students_name ON Students(full_name)');
    await db.execute('CREATE INDEX idx_groups_teacher ON Groups(teacher_id)');
    await db.execute('CREATE INDEX idx_sessions_date ON Sessions(session_date)');
    await db.execute('CREATE INDEX idx_sessions_teacher_date ON Sessions(teacher_id, session_date)');
    await db.execute('CREATE INDEX idx_attendance_student_date ON Attendance(student_id, attendance_date)');
    await db.execute('CREATE INDEX idx_mem_student_surah ON MemorizationRecords(student_id, surah_number)');
    await db.execute('CREATE INDEX idx_rev_student_surah ON RevisionRecords(student_id, surah_number)');
    await db.execute('CREATE INDEX idx_assessments_student ON TajweedAssessments(student_id)');
    await db.execute('CREATE INDEX idx_assignments_teacher ON Assignments(teacher_id, status)');
    await db.execute('CREATE INDEX idx_sync_pending ON SyncQueue(sync_status)');
  }

  /// Exports the entire database as a structured JSON backup string.
  Future<String> exportBackupJson() async {
    final db = await database;
    final Map<String, dynamic> backup = {
      'app': AppConstants.appName,
      'schema_version': AppConstants.dbVersion,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'tables': <String, List<Map<String, dynamic>>>{},
    };
    final tablesMap = backup['tables'] as Map<String, List<Map<String, dynamic>>>;
    for (final table in backupTables) {
      final rows = await db.query(table);
      tablesMap[table] = rows;
    }
    return const JsonEncoder.withIndent('  ').convert(backup);
  }

  /// Restores database from a validated JSON backup string inside a transaction.
  Future<int> restoreBackupJson(String jsonString) async {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic> || decoded['tables'] is! Map<String, dynamic>) {
      throw const FormatException('ملف النسخة الاحتياطية غير صالح أو تالف.');
    }
    final tablesMap = decoded['tables'] as Map<String, dynamic>;
    final db = await database;
    int restoredRows = 0;

    await db.execute('PRAGMA foreign_keys = OFF');
    try {
      await db.transaction((txn) async {
        for (final table in backupTables.reversed) {
          await txn.delete(table);
        }
        for (final table in backupTables) {
          final rows = tablesMap[table];
          if (rows is List) {
            for (final row in rows) {
              if (row is Map<String, dynamic>) {
                await txn.insert(table, row, conflictAlgorithm: ConflictAlgorithm.replace);
                restoredRows++;
              }
            }
          }
        }
      });
    } finally {
      await db.execute('PRAGMA foreign_keys = ON');
    }
    return restoredRows;
  }
}
