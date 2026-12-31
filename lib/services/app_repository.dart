import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/app_constants.dart';
import '../core/data/quran_data.dart';
import '../core/utils/date_utils.dart';
import '../database/app_database.dart';
import '../models/models.dart';
import 'notification_service.dart';
import 'quran_progress_service.dart';
import 'security_service.dart';

class ScheduleConflict {
  final String conflictingGroupName;
  final String date;
  final String startTime;
  final String endTime;

  const ScheduleConflict({
    required this.conflictingGroupName,
    required this.date,
    required this.startTime,
    required this.endTime,
  });
}

class AdminDashboardStats {
  final int totalTeachers;
  final int activeTeachers;
  final int totalStudents;
  final int totalGroups;
  final int activeGroups;
  final int pausedGroups;
  final int todaySessionsCount;
  final int presentToday;
  final int absentToday;
  final int lateToday;
  final int totalNewMemAyahsThisMonth;
  final int totalRevisionAyahsThisMonth;
  final double monthlyAttendanceRate;
  final int overdueAssignmentsCount;
  final int pendingSyncCount;
  final int alertsCount;

  const AdminDashboardStats({
    required this.totalTeachers,
    required this.activeTeachers,
    required this.totalStudents,
    required this.totalGroups,
    required this.activeGroups,
    required this.pausedGroups,
    required this.todaySessionsCount,
    required this.presentToday,
    required this.absentToday,
    required this.lateToday,
    required this.totalNewMemAyahsThisMonth,
    required this.totalRevisionAyahsThisMonth,
    required this.monthlyAttendanceRate,
    required this.overdueAssignmentsCount,
    required this.pendingSyncCount,
    required this.alertsCount,
  });
}

class TeacherDashboardStats {
  final int groupsCount;
  final int studentsCount;
  final List<QuranSession> todaySessions;
  final QuranSession? nextSession;
  final int studentsWithPendingAssignments;
  final List<Student> frequentlyAbsentStudents;
  final List<MemorizationRecord> recentMemorizations;
  final int overdueAssignmentsCount;

  const TeacherDashboardStats({
    required this.groupsCount,
    required this.studentsCount,
    required this.todaySessions,
    this.nextSession,
    required this.studentsWithPendingAssignments,
    required this.frequentlyAbsentStudents,
    required this.recentMemorizations,
    required this.overdueAssignmentsCount,
  });
}

class SearchFilter {
  final String? query;
  final String? teacherId;
  final String? groupId;
  final int? surahNumber;
  final String? sessionDate;
  final String? attendanceStatus;
  final String? memorizationLevel;
  final String? assignmentStatus;

  const SearchFilter({
    this.query,
    this.teacherId,
    this.groupId,
    this.surahNumber,
    this.sessionDate,
    this.attendanceStatus,
    this.memorizationLevel,
    this.assignmentStatus,
  });
}

/// Complete offline-first repository implementing all business logic,
/// strict RBAC permissions, audit logging, sync outbox queueing, and historical integrity.
class AppRepository {
  AppRepository({AppDatabase? database}) : _appDb = database ?? AppDatabase.instance;

  final AppDatabase _appDb;
  final Uuid _uuid = const Uuid();

  Future<Database> get _db => _appDb.database;

  String _newId() => _uuid.v4();
  String _now() => AppDateUtils.nowIsoUtc();

  Future<void> _logAuditAndSync(
    DatabaseExecutor txn, {
    required AppUser actor,
    required String action,
    required String entityType,
    required String entityId,
    required String summary,
    Map<String, dynamic>? payload,
    String syncOp = 'upsert',
  }) async {
    final now = _now();
    await txn.insert('AuditLogs', {
      'id': _newId(),
      'user_id': actor.id,
      'user_role': actor.role,
      'action': action,
      'entity_type': entityType,
      'entity_id': entityId,
      'summary': summary,
      'metadata_json': payload == null ? null : jsonEncode(payload),
      'created_at': now,
    });
    if (payload != null) {
      await txn.insert('SyncQueue', {
        'id': _newId(),
        'entity_type': entityType,
        'entity_id': entityId,
        'operation': syncOp,
        'payload_json': jsonEncode(payload),
        'created_at': now,
        'sync_status': 'pending',
      });
    }
  }

  // ===================== AUTH & USERS =====================

  Future<bool> hasAnyAdmin() async {
    final db = await _db;
    final res = await db.rawQuery(
      "SELECT COUNT(*) as c FROM Users WHERE role = 'admin'",
    );
    return (Sqflite.firstIntValue(res) ?? 0) > 0;
  }

  Future<AppUser> createInitialAdmin({
    required String fullName,
    required String username,
    required String password,
    String? email,
    String? phone,
  }) async {
    if (await hasAnyAdmin()) {
      throw StateError('تم إنشاء حساب المدير الرئيسي مسبقًا.');
    }
    final cleanUsername = username.trim().toLowerCase();
    if (cleanUsername.length < 3) {
      throw ArgumentError('اسم المستخدم يجب أن يكون 3 أحرف على الأقل.');
    }
    if (password.length < 6) {
      throw ArgumentError('كلمة المرور يجب أن تكون 6 أحرف على الأقل.');
    }
    final salt = SecurityService.generateSalt();
    final hash = SecurityService.hashPassword(password, salt);
    final now = _now();
    final user = AppUser(
      id: _newId(),
      username: cleanUsername,
      email: email?.trim(),
      fullName: fullName.trim(),
      phone: phone?.trim(),
      passwordHash: hash,
      passwordSalt: salt,
      role: AppConstants.roleAdmin,
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );

    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert('Users', user.toMap());
      await _logAuditAndSync(
        txn,
        actor: user,
        action: 'create_admin',
        entityType: 'Users',
        entityId: user.id,
        summary: 'إنشاء حساب المدير الرئيسي: ${user.fullName}',
      );
      await txn.insert(
        'AppSettings',
        {
          'key': 'academy_name',
          'value': 'رفيق القرآن',
          'updated_at': now,
          'updated_by': user.id,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    return user;
  }

  Future<AppUser?> authenticate(String username, String password) async {
    final db = await _db;
    final rows = await db.query(
      'Users',
      where: 'LOWER(username) = ?',
      whereArgs: [username.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final user = AppUser.fromMap(rows.first);
    if (!user.isActive) {
      throw const UnauthorizedAccessException('تم إيقاف هذا الحساب مؤقتًا. تواصل مع مدير النظام.');
    }
    final ok = SecurityService.verifyPassword(password, user.passwordSalt, user.passwordHash);
    if (!ok) return null;

    final now = _now();
    await db.update('Users', {'last_login_at': now}, where: 'id = ?', whereArgs: [user.id]);
    return user;
  }

  Future<AppUser?> getUserById(String id) async {
    final db = await _db;
    final rows = await db.query('Users', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  Future<Teacher?> getTeacherByUserId(String userId) async {
    final db = await _db;
    final rows = await db.query('Teachers', where: 'user_id = ?', whereArgs: [userId], limit: 1);
    if (rows.isEmpty) return null;
    return Teacher.fromMap(rows.first);
  }

  Future<ParentRecord?> getParentByUserId(String userId) async {
    final db = await _db;
    final rows = await db.query('Parents', where: 'user_id = ?', whereArgs: [userId], limit: 1);
    if (rows.isEmpty) return null;
    return ParentRecord.fromMap(rows.first);
  }

  Future<List<String>> getParentStudentIds(String parentId) async {
    final db = await _db;
    final rows = await db.query(
      'ParentStudents',
      columns: ['student_id'],
      where: 'parent_id = ?',
      whereArgs: [parentId],
    );
    return rows.map((r) => r['student_id'] as String).toList();
  }

  Future<void> changePassword({
    required AppUser actor,
    required String targetUserId,
    required String newPassword,
  }) async {
    if (!actor.isAdmin && actor.id != targetUserId) {
      throw const UnauthorizedAccessException('غير مصرح لك بتغيير كلمة مرور مستخدم آخر.');
    }
    if (newPassword.length < 6) {
      throw ArgumentError('كلمة المرور يجب أن تكون 6 أحرف على الأقل.');
    }
    final salt = SecurityService.generateSalt();
    final hash = SecurityService.hashPassword(newPassword, salt);
    final now = _now();
    final db = await _db;
    await db.transaction((txn) async {
      await txn.update(
        'Users',
        {'password_hash': hash, 'password_salt': salt, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [targetUserId],
      );
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'change_password',
        entityType: 'Users',
        entityId: targetUserId,
        summary: 'تم تغيير كلمة المرور للمستخدم',
      );
    });
  }

  // ===================== TEACHERS (Admin only for create/toggle) =====================

  Future<Teacher> createTeacher({
    required AppUser actor,
    required String fullName,
    required String username,
    required String password,
    required String phone,
    String? email,
    String? specialization,
    bool canAddStudents = true,
    String? notes,
  }) async {
    SecurityService.requireAdmin(actor);
    if (password.length < 6) {
      throw ArgumentError('كلمة مرور المحفظ يجب أن تكون 6 أحرف على الأقل.');
    }
    final cleanUser = username.trim().toLowerCase();
    final salt = SecurityService.generateSalt();
    final hash = SecurityService.hashPassword(password, salt);
    final now = _now();
    final userId = _newId();
    final teacherId = _newId();

    final user = AppUser(
      id: userId,
      username: cleanUser,
      email: email?.trim(),
      fullName: fullName.trim(),
      phone: phone.trim(),
      passwordHash: hash,
      passwordSalt: salt,
      role: AppConstants.roleTeacher,
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );

    final teacher = Teacher(
      id: teacherId,
      userId: userId,
      fullName: fullName.trim(),
      phone: phone.trim(),
      email: email?.trim(),
      specialization: specialization?.trim(),
      canAddStudents: canAddStudents,
      notes: notes?.trim(),
      isActive: true,
      createdBy: actor.id,
      createdAt: now,
      updatedAt: now,
    );

    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert('Users', user.toMap());
      await txn.insert('Teachers', teacher.toMap());
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'create_teacher',
        entityType: 'Teachers',
        entityId: teacher.id,
        summary: 'إضافة المحفظ: ${teacher.fullName}',
        payload: teacher.toMap(),
      );
    });
    return teacher;
  }

  Future<void> updateTeacher({
    required AppUser actor,
    required Teacher teacher,
  }) async {
    SecurityService.requireAdmin(actor);
    final now = _now();
    final updated = Teacher(
      id: teacher.id,
      userId: teacher.userId,
      fullName: teacher.fullName.trim(),
      phone: teacher.phone.trim(),
      email: teacher.email?.trim(),
      specialization: teacher.specialization?.trim(),
      canAddStudents: teacher.canAddStudents,
      notes: teacher.notes?.trim(),
      isActive: teacher.isActive,
      createdBy: teacher.createdBy,
      createdAt: teacher.createdAt,
      updatedAt: now,
    );
    final db = await _db;
    await db.transaction((txn) async {
      await txn.update('Teachers', updated.toMap(), where: 'id = ?', whereArgs: [teacher.id]);
      await txn.update(
        'Users',
        {
          'full_name': updated.fullName,
          'phone': updated.phone,
          'email': updated.email,
          'is_active': updated.isActive ? 1 : 0,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [updated.userId],
      );
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'update_teacher',
        entityType: 'Teachers',
        entityId: updated.id,
        summary: 'تحديث بيانات المحفظ: ${updated.fullName}',
        payload: updated.toMap(),
      );
    });
  }

  Future<void> setTeacherActive({
    required AppUser actor,
    required String teacherId,
    required bool isActive,
  }) async {
    SecurityService.requireAdmin(actor);
    final db = await _db;
    final rows = await db.query('Teachers', where: 'id = ?', whereArgs: [teacherId], limit: 1);
    if (rows.isEmpty) return;
    final t = Teacher.fromMap(rows.first);
    final now = _now();
    await db.transaction((txn) async {
      await txn.update('Teachers', {'is_active': isActive ? 1 : 0, 'updated_at': now},
          where: 'id = ?', whereArgs: [teacherId]);
      await txn.update('Users', {'is_active': isActive ? 1 : 0, 'updated_at': now},
          where: 'id = ?', whereArgs: [t.userId]);
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: isActive ? 'activate_teacher' : 'deactivate_teacher',
        entityType: 'Teachers',
        entityId: teacherId,
        summary: isActive
            ? 'تفعيل حساب المحفظ: ${t.fullName}'
            : 'إيقاف حساب المحفظ دون حذف بياناته: ${t.fullName}',
      );
    });
  }

  Future<List<Teacher>> getTeachers({required AppUser actor, String? actorTeacherId}) async {
    final db = await _db;
    if (actor.isAdmin) {
      final rows = await db.query('Teachers', orderBy: 'full_name ASC');
      return rows.map(Teacher.fromMap).toList();
    }
    if (actor.isTeacher && actorTeacherId != null) {
      final rows = await db.query('Teachers', where: 'id = ?', whereArgs: [actorTeacherId]);
      return rows.map(Teacher.fromMap).toList();
    }
    return [];
  }

  Future<Teacher?> getTeacherById(String id) async {
    final db = await _db;
    final rows = await db.query('Teachers', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Teacher.fromMap(rows.first);
  }

  // ===================== GROUPS =====================

  Future<List<ScheduleConflict>> detectTeacherConflicts({
    required String teacherId,
    required List<int> daysOfWeek,
    required String startTime,
    required String endTime,
    String? excludeGroupId,
  }) async {
    final db = await _db;
    final rows = await db.query(
      'Groups',
      where: "teacher_id = ? AND status = 'active'",
      whereArgs: [teacherId],
    );
    final conflicts = <ScheduleConflict>[];
    for (final r in rows) {
      final g = QuranGroup.fromMap(r);
      if (excludeGroupId != null && g.id == excludeGroupId) continue;
      for (final d in daysOfWeek) {
        if (g.daysOfWeek.contains(d) &&
            AppDateUtils.rangesOverlap(startTime, endTime, g.startTime, g.endTime)) {
          conflicts.add(ScheduleConflict(
            conflictingGroupName: g.name,
            date: AppConstants.dayName(d),
            startTime: g.startTime,
            endTime: g.endTime,
          ));
        }
      }
    }
    return conflicts;
  }

  Future<QuranGroup> createGroup({
    required AppUser actor,
    required String name,
    required String code,
    required String teacherId,
    required String groupType,
    required String educationLevel,
    required List<int> daysOfWeek,
    required String startTime,
    required String endTime,
    int? durationMinutes,
    String? meetingLink,
    String? notes,
  }) async {
    SecurityService.requireAdmin(actor);
    final now = _now();
    final dur = durationMinutes ??
        (AppDateUtils.timeToMinutes(endTime) - AppDateUtils.timeToMinutes(startTime)).clamp(15, 360);
    final group = QuranGroup(
      id: _newId(),
      name: name.trim(),
      code: code.trim().toUpperCase(),
      teacherId: teacherId,
      groupType: groupType,
      educationLevel: educationLevel.trim(),
      daysOfWeek: daysOfWeek,
      startTime: startTime,
      endTime: endTime,
      durationMinutes: dur,
      meetingLink: meetingLink?.trim(),
      status: AppConstants.groupActive,
      notes: notes?.trim(),
      createdBy: actor.id,
      createdAt: now,
      updatedAt: now,
    );

    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert('Groups', group.toMap());
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'create_group',
        entityType: 'Groups',
        entityId: group.id,
        summary: 'إنشاء حلقة: ${group.name} (${group.code})',
        payload: group.toMap(),
      );
    });

    // Generate upcoming 30 days of recurring sessions
    await ensureRecurringSessions(group: group, actor: actor, daysAhead: 30);
    return group;
  }

  Future<void> updateGroup({
    required AppUser actor,
    required String? actorTeacherId,
    required QuranGroup group,
  }) async {
    SecurityService.requireTeacherAccess(
      actor: actor,
      actorTeacherId: actorTeacherId,
      targetTeacherId: group.teacherId,
    );
    final now = _now();
    final updated = QuranGroup(
      id: group.id,
      name: group.name.trim(),
      code: group.code.trim().toUpperCase(),
      teacherId: group.teacherId,
      groupType: group.groupType,
      educationLevel: group.educationLevel.trim(),
      daysOfWeek: group.daysOfWeek,
      startTime: group.startTime,
      endTime: group.endTime,
      durationMinutes: group.durationMinutes,
      meetingLink: group.meetingLink?.trim(),
      status: group.status,
      notes: group.notes?.trim(),
      createdBy: group.createdBy,
      createdAt: group.createdAt,
      updatedAt: now,
    );
    final db = await _db;
    await db.transaction((txn) async {
      await txn.update('Groups', updated.toMap(), where: 'id = ?', whereArgs: [group.id]);
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'update_group',
        entityType: 'Groups',
        entityId: group.id,
        summary: 'تعديل بيانات الحلقة: ${updated.name}',
        payload: updated.toMap(),
      );
    });
  }

  Future<void> reassignGroupTeacher({
    required AppUser actor,
    required String groupId,
    required String newTeacherId,
  }) async {
    SecurityService.requireAdmin(actor);
    final db = await _db;
    final now = _now();
    await db.transaction((txn) async {
      await txn.update(
        'Groups',
        {'teacher_id': newTeacherId, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [groupId],
      );
      await txn.update(
        'Students',
        {'current_teacher_id': newTeacherId, 'updated_at': now},
        where: 'current_group_id = ?',
        whereArgs: [groupId],
      );
      await txn.update(
        'Sessions',
        {'teacher_id': newTeacherId, 'updated_at': now},
        where: "group_id = ? AND status = 'scheduled' AND session_date >= ?",
        whereArgs: [groupId, AppDateUtils.todayIso()],
      );
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'reassign_group_teacher',
        entityType: 'Groups',
        entityId: groupId,
        summary: 'تغيير المحفظ المسؤول عن الحلقة مع الحفاظ على السجل التاريخي',
      );
    });
  }

  Future<List<QuranGroup>> getGroups({
    required AppUser actor,
    String? actorTeacherId,
    String? teacherFilterId,
  }) async {
    final db = await _db;
    if (actor.isAdmin) {
      final rows = teacherFilterId != null
          ? await db.query('Groups',
              where: 'teacher_id = ?', whereArgs: [teacherFilterId], orderBy: 'name ASC')
          : await db.query('Groups', orderBy: 'name ASC');
      return rows.map(QuranGroup.fromMap).toList();
    }
    if (actor.isTeacher && actorTeacherId != null) {
      final rows = await db.query(
        'Groups',
        where: 'teacher_id = ?',
        whereArgs: [actorTeacherId],
        orderBy: 'name ASC',
      );
      return rows.map(QuranGroup.fromMap).toList();
    }
    if (actor.isParent) {
      final parent = await getParentByUserId(actor.id);
      if (parent == null) return [];
      final studentIds = await getParentStudentIds(parent.id);
      if (studentIds.isEmpty) return [];
      final placeholders = List.filled(studentIds.length, '?').join(',');
      final rows = await db.rawQuery('''
        SELECT DISTINCT g.* FROM Groups g
        INNER JOIN Students s ON s.current_group_id = g.id
        WHERE s.id IN ($placeholders)
      ''', studentIds);
      return rows.map(QuranGroup.fromMap).toList();
    }
    return [];
  }

  Future<QuranGroup?> getGroupById(String groupId) async {
    final db = await _db;
    final rows = await db.query('Groups', where: 'id = ?', whereArgs: [groupId], limit: 1);
    if (rows.isEmpty) return null;
    return QuranGroup.fromMap(rows.first);
  }

  // ===================== PARENTS =====================

  Future<ParentRecord> createOrFindParent({
    required AppUser actor,
    required String fullName,
    required String phone,
    String? notes,
    bool createUserAccount = false,
    String? username,
    String? password,
  }) async {
    final db = await _db;
    final existing = await db.query(
      'Parents',
      where: 'phone = ?',
      whereArgs: [phone.trim()],
      limit: 1,
    );
    if (existing.isNotEmpty && !createUserAccount) {
      return ParentRecord.fromMap(existing.first);
    }
    final now = _now();
    String? userId;
    if (createUserAccount && username != null && password != null && password.length >= 6) {
      SecurityService.requireAdmin(actor);
      userId = _newId();
      final salt = SecurityService.generateSalt();
      final hash = SecurityService.hashPassword(password, salt);
      await db.insert('Users', {
        'id': userId,
        'username': username.trim().toLowerCase(),
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'password_hash': hash,
        'password_salt': salt,
        'role': AppConstants.roleParent,
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      });
    }
    final parent = ParentRecord(
      id: _newId(),
      userId: userId,
      fullName: fullName.trim(),
      phone: phone.trim(),
      notes: notes?.trim(),
      isActive: true,
      createdBy: actor.id,
      createdAt: now,
      updatedAt: now,
    );
    await db.transaction((txn) async {
      await txn.insert('Parents', parent.toMap());
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'create_parent',
        entityType: 'Parents',
        entityId: parent.id,
        summary: 'إضافة ولي أمر: ${parent.fullName}',
        payload: parent.toMap(),
      );
    });
    return parent;
  }

  Future<List<ParentRecord>> getParents({required AppUser actor, String? actorTeacherId}) async {
    final db = await _db;
    if (actor.isAdmin) {
      final rows = await db.query('Parents', orderBy: 'full_name ASC');
      return rows.map(ParentRecord.fromMap).toList();
    }
    if (actor.isTeacher && actorTeacherId != null) {
      final rows = await db.rawQuery('''
        SELECT DISTINCT p.* FROM Parents p
        LEFT JOIN ParentStudents ps ON ps.parent_id = p.id
        LEFT JOIN Students s ON s.id = ps.student_id OR s.parent_id = p.id
        WHERE s.current_teacher_id = ?
        ORDER BY p.full_name ASC
      ''', [actorTeacherId]);
      return rows.map(ParentRecord.fromMap).toList();
    }
    return [];
  }

  Future<List<Student>> getStudentsForParent(String parentId) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT DISTINCT s.* FROM Students s
      LEFT JOIN ParentStudents ps ON ps.student_id = s.id
      WHERE ps.parent_id = ? OR s.parent_id = ?
      ORDER BY s.full_name ASC
    ''', [parentId, parentId]);
    return rows.map(Student.fromMap).toList();
  }

  Future<void> logParentContact({
    required AppUser actor,
    String? parentId,
    String? studentId,
    String? teacherId,
    required String channel,
    required String messageType,
    required String messagePreview,
    required String confirmedStatus,
  }) async {
    final db = await _db;
    final log = ParentContactLog(
      id: _newId(),
      parentId: parentId,
      studentId: studentId,
      teacherId: teacherId,
      channel: channel,
      messageType: messageType,
      messagePreview: messagePreview,
      confirmedStatus: confirmedStatus,
      createdAt: _now(),
    );
    await db.insert('ParentContactLogs', log.toMap());
  }

  Future<List<ParentContactLog>> getParentContactLogs({String? parentId, String? studentId}) async {
    final db = await _db;
    if (parentId != null) {
      final rows = await db.query('ParentContactLogs',
          where: 'parent_id = ?', whereArgs: [parentId], orderBy: 'created_at DESC');
      return rows.map(ParentContactLog.fromMap).toList();
    }
    if (studentId != null) {
      final rows = await db.query('ParentContactLogs',
          where: 'student_id = ?', whereArgs: [studentId], orderBy: 'created_at DESC');
      return rows.map(ParentContactLog.fromMap).toList();
    }
    final rows = await db.query('ParentContactLogs', orderBy: 'created_at DESC', limit: 50);
    return rows.map(ParentContactLog.fromMap).toList();
  }

  // ===================== STUDENTS & TRANSFERS =====================

  Future<Student> createStudent({
    required AppUser actor,
    required String? actorTeacherId,
    required String fullName,
    String? photoPath,
    required int age,
    required String phone,
    String? parentName,
    String? parentPhone,
    required String studentType,
    required String? teacherId,
    required String? groupId,
    String? joinDate,
    required String memorizationLevel,
    required String tajweedLevel,
    String? notes,
  }) async {
    final resolvedTeacherId = actor.isTeacher ? actorTeacherId : teacherId;
    if (resolvedTeacherId == null) {
      throw ArgumentError('يجب تحديد المحفظ المسؤول عن الطالب.');
    }
    if (actor.isTeacher) {
      final t = await getTeacherById(actorTeacherId!);
      if (t == null || !t.canAddStudents) {
        throw const UnauthorizedAccessException('ليست لديك صلاحية إضافة طلاب جدد. تواصل مع المدير.');
      }
      if (groupId != null) {
        final g = await getGroupById(groupId);
        if (g != null && g.teacherId != actorTeacherId) {
          throw const UnauthorizedAccessException('لا يمكنك إضافة طالب لحلقة محفظ آخر.');
        }
      }
    }

    String? parentId;
    if ((parentName?.trim().isNotEmpty ?? false) && (parentPhone?.trim().isNotEmpty ?? false)) {
      final parent = await createOrFindParent(
        actor: actor,
        fullName: parentName!.trim(),
        phone: parentPhone!.trim(),
      );
      parentId = parent.id;
    }

    final now = _now();
    final student = Student(
      id: _newId(),
      fullName: fullName.trim(),
      photoPath: photoPath,
      age: age,
      phone: phone.trim(),
      parentId: parentId,
      parentName: parentName?.trim(),
      parentPhone: parentPhone?.trim(),
      studentType: studentType,
      currentTeacherId: resolvedTeacherId,
      currentGroupId: groupId,
      joinDate: joinDate ?? AppDateUtils.todayIso(),
      memorizationLevel: memorizationLevel,
      tajweedLevel: tajweedLevel,
      notes: notes?.trim(),
      isActive: true,
      createdBy: actor.id,
      createdAt: now,
      updatedAt: now,
    );

    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert('Students', student.toMap());
      if (parentId != null) {
        await txn.insert(
          'ParentStudents',
          {
            'id': _newId(),
            'parent_id': parentId,
            'student_id': student.id,
            'relationship': 'ولي أمر',
            'created_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      if (groupId != null) {
        await txn.insert('GroupStudents', {
          'id': _newId(),
          'group_id': groupId,
          'student_id': student.id,
          'teacher_id': resolvedTeacherId,
          'joined_at': student.joinDate,
          'left_at': null,
          'status': 'active',
          'created_by': actor.id,
          'created_at': now,
          'updated_at': now,
        });
      }
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'create_student',
        entityType: 'Students',
        entityId: student.id,
        summary: 'إضافة الطالب: ${student.fullName}',
        payload: student.toMap(),
      );
    });
    return student;
  }

  Future<void> updateStudent({
    required AppUser actor,
    required String? actorTeacherId,
    required Student student,
  }) async {
    SecurityService.requireStudentAccess(
      actor: actor,
      actorTeacherId: actorTeacherId,
      student: student,
    );
    final now = _now();
    final updated = Student(
      id: student.id,
      fullName: student.fullName.trim(),
      photoPath: student.photoPath,
      age: student.age,
      phone: student.phone.trim(),
      parentId: student.parentId,
      parentName: student.parentName?.trim(),
      parentPhone: student.parentPhone?.trim(),
      studentType: student.studentType,
      currentTeacherId: student.currentTeacherId,
      currentGroupId: student.currentGroupId,
      joinDate: student.joinDate,
      memorizationLevel: student.memorizationLevel,
      tajweedLevel: student.tajweedLevel,
      lastSurahNumber: student.lastSurahNumber,
      lastAyahNumber: student.lastAyahNumber,
      memorizedAyahsCount: student.memorizedAyahsCount,
      notes: student.notes?.trim(),
      isActive: student.isActive,
      createdBy: student.createdBy,
      createdAt: student.createdAt,
      updatedAt: now,
    );
    final db = await _db;
    await db.transaction((txn) async {
      await txn.update('Students', updated.toMap(), where: 'id = ?', whereArgs: [student.id]);
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'update_student',
        entityType: 'Students',
        entityId: student.id,
        summary: 'تعديل ملف الطالب: ${updated.fullName}',
        payload: updated.toMap(),
      );
    });
  }

  /// Transfers a student to a new group/teacher WITHOUT deleting ANY historical
  /// memorization, revision, attendance, assessment, or group membership records!
  Future<void> transferStudent({
    required AppUser actor,
    required String studentId,
    required String newGroupId,
    required String newTeacherId,
    String? reason,
  }) async {
    SecurityService.requireAdmin(actor);
    final db = await _db;
    final sRows = await db.query('Students', where: 'id = ?', whereArgs: [studentId], limit: 1);
    if (sRows.isEmpty) throw StateError('الطالب غير موجود.');
    final student = Student.fromMap(sRows.first);
    final now = _now();
    final today = AppDateUtils.todayIso();

    await db.transaction((txn) async {
      // Close active enrollment history row (keep it permanently!)
      await txn.update(
        'GroupStudents',
        {
          'left_at': today,
          'status': 'transferred',
          'transfer_reason': reason?.trim(),
          'updated_at': now,
        },
        where: "student_id = ? AND status = 'active'",
        whereArgs: [studentId],
      );

      // Insert new active enrollment row
      await txn.insert('GroupStudents', {
        'id': _newId(),
        'group_id': newGroupId,
        'student_id': studentId,
        'teacher_id': newTeacherId,
        'joined_at': today,
        'left_at': null,
        'status': 'active',
        'transfer_reason': reason?.trim(),
        'created_by': actor.id,
        'created_at': now,
        'updated_at': now,
      });

      // Update student's current pointer ONLY (all historical tables remain untouched!)
      await txn.update(
        'Students',
        {
          'current_group_id': newGroupId,
          'current_teacher_id': newTeacherId,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [studentId],
      );

      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'transfer_student',
        entityType: 'Students',
        entityId: studentId,
        summary: 'نقل الطالب ${student.fullName} مع الاحتفاظ الكامل بسجله التاريخي',
        payload: {
          'student_id': studentId,
          'old_group_id': student.currentGroupId,
          'old_teacher_id': student.currentTeacherId,
          'new_group_id': newGroupId,
          'new_teacher_id': newTeacherId,
          'reason': reason,
        },
      );
    });
  }

  Future<List<Student>> getStudents({
    required AppUser actor,
    String? actorTeacherId,
    String? groupId,
    String? teacherFilterId,
    String? searchQuery,
  }) async {
    final db = await _db;
    final whereParts = <String>[];
    final args = <dynamic>[];

    if (actor.isTeacher) {
      if (actorTeacherId == null) return [];
      whereParts.add('current_teacher_id = ?');
      args.add(actorTeacherId);
    } else if (actor.isParent) {
      final parent = await getParentByUserId(actor.id);
      if (parent == null) return [];
      final ids = await getParentStudentIds(parent.id);
      if (ids.isEmpty) return [];
      whereParts.add('id IN (${List.filled(ids.length, '?').join(',')})');
      args.addAll(ids);
    } else if (teacherFilterId != null && teacherFilterId.isNotEmpty) {
      whereParts.add('current_teacher_id = ?');
      args.add(teacherFilterId);
    }

    if (groupId != null && groupId.isNotEmpty) {
      whereParts.add('current_group_id = ?');
      args.add(groupId);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = '%${searchQuery.trim()}%';
      whereParts.add('(full_name LIKE ? OR phone LIKE ? OR parent_phone LIKE ? OR parent_name LIKE ?)');
      args.addAll([q, q, q, q]);
    }

    final rows = await db.query(
      'Students',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'full_name ASC',
    );
    return rows.map(Student.fromMap).toList();
  }

  Future<Student?> getStudentById({
    required AppUser actor,
    required String? actorTeacherId,
    required String studentId,
  }) async {
    final db = await _db;
    final rows = await db.query('Students', where: 'id = ?', whereArgs: [studentId], limit: 1);
    if (rows.isEmpty) return null;
    final student = Student.fromMap(rows.first);
    List<String> parentIds = [];
    if (actor.isParent) {
      final parent = await getParentByUserId(actor.id);
      if (parent != null) parentIds = await getParentStudentIds(parent.id);
    }
    SecurityService.requireStudentAccess(
      actor: actor,
      actorTeacherId: actorTeacherId,
      student: student,
      parentStudentIds: parentIds,
    );
    return student;
  }

  Future<List<GroupStudentHistory>> getStudentTransferHistory({
    required AppUser actor,
    required String? actorTeacherId,
    required String studentId,
  }) async {
    await getStudentById(actor: actor, actorTeacherId: actorTeacherId, studentId: studentId);
    final db = await _db;
    final rows = await db.query(
      'GroupStudents',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'joined_at DESC, created_at DESC',
    );
    return rows.map(GroupStudentHistory.fromMap).toList();
  }

  // ===================== SESSIONS & CALENDAR =====================

  /// Generates recurring weekly sessions for the next [daysAhead] days using Africa/Cairo.
  Future<int> ensureRecurringSessions({
    required QuranGroup group,
    required AppUser actor,
    int daysAhead = 30,
  }) async {
    if (group.status != AppConstants.groupActive || group.daysOfWeek.isEmpty) return 0;
    final db = await _db;
    final today = AppDateUtils.nowCairo();
    int created = 0;

    for (int i = 0; i <= daysAhead; i++) {
      final date = today.add(Duration(days: i));
      if (!group.daysOfWeek.contains(date.weekday)) continue;
      final iso = AppDateUtils.isoDate(date);
      final existing = await db.query(
        'Sessions',
        where: 'group_id = ? AND session_date = ? AND is_exceptional = 0',
        whereArgs: [group.id, iso],
        limit: 1,
      );
      if (existing.isNotEmpty) continue;

      final now = _now();
      final session = QuranSession(
        id: _newId(),
        groupId: group.id,
        teacherId: group.teacherId,
        title: 'حصة ${group.name}',
        sessionDate: iso,
        startTime: group.startTime,
        endTime: group.endTime,
        durationMinutes: group.durationMinutes,
        timezone: AppConstants.defaultTimezone,
        isExceptional: false,
        isRescheduled: false,
        status: AppConstants.sessionScheduled,
        meetingLink: group.meetingLink,
        createdBy: actor.id,
        createdAt: now,
        updatedAt: now,
      );
      await db.insert('Sessions', session.toMap());
      created++;
    }
    return created;
  }

  Future<QuranSession> createExceptionalSession({
    required AppUser actor,
    required String? actorTeacherId,
    required QuranGroup group,
    required String sessionDate,
    required String startTime,
    required String endTime,
    String? title,
    String? meetingLink,
    String? notes,
  }) async {
    SecurityService.requireTeacherAccess(
      actor: actor,
      actorTeacherId: actorTeacherId,
      targetTeacherId: group.teacherId,
    );
    final dur = (AppDateUtils.timeToMinutes(endTime) - AppDateUtils.timeToMinutes(startTime)).clamp(15, 360);
    final now = _now();
    final session = QuranSession(
      id: _newId(),
      groupId: group.id,
      teacherId: group.teacherId,
      title: (title?.trim().isNotEmpty ?? false) ? title!.trim() : 'حصة استثنائية - ${group.name}',
      sessionDate: sessionDate,
      startTime: startTime,
      endTime: endTime,
      durationMinutes: dur,
      timezone: AppConstants.defaultTimezone,
      isExceptional: true,
      status: AppConstants.sessionScheduled,
      meetingLink: meetingLink?.trim().isNotEmpty == true ? meetingLink!.trim() : group.meetingLink,
      notes: notes?.trim(),
      createdBy: actor.id,
      createdAt: now,
      updatedAt: now,
    );
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert('Sessions', session.toMap());
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'create_exceptional_session',
        entityType: 'Sessions',
        entityId: session.id,
        summary: 'إضافة حصة استثنائية لحلقة ${group.name} بتاريخ $sessionDate',
        payload: session.toMap(),
      );
    });
    return session;
  }

  Future<void> updateSession({
    required AppUser actor,
    required String? actorTeacherId,
    required QuranSession session,
  }) async {
    SecurityService.requireTeacherAccess(
      actor: actor,
      actorTeacherId: actorTeacherId,
      targetTeacherId: session.teacherId,
    );
    final now = _now();
    final updated = QuranSession(
      id: session.id,
      groupId: session.groupId,
      teacherId: session.teacherId,
      title: session.title,
      sessionDate: session.sessionDate,
      startTime: session.startTime,
      endTime: session.endTime,
      durationMinutes: session.durationMinutes,
      timezone: session.timezone,
      isExceptional: session.isExceptional,
      isRescheduled: session.isRescheduled,
      status: session.status,
      meetingLink: session.meetingLink,
      notes: session.notes,
      createdBy: session.createdBy,
      createdAt: session.createdAt,
      updatedAt: now,
    );
    final db = await _db;
    await db.transaction((txn) async {
      await txn.update('Sessions', updated.toMap(), where: 'id = ?', whereArgs: [session.id]);
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'update_session',
        entityType: 'Sessions',
        entityId: session.id,
        summary: 'تحديث حصة بتاريخ ${updated.sessionDate} (${AppConstants.sessionStatusLabel(updated.status)})',
        payload: updated.toMap(),
      );
    });
  }

  Future<QuranSession> getOrCreateTodaySession({
    required AppUser actor,
    required String? actorTeacherId,
    required QuranGroup group,
    String? forDate,
  }) async {
    SecurityService.requireTeacherAccess(
      actor: actor,
      actorTeacherId: actorTeacherId,
      targetTeacherId: group.teacherId,
    );
    final date = forDate ?? AppDateUtils.todayIso();
    final db = await _db;
    final rows = await db.query(
      'Sessions',
      where: 'group_id = ? AND session_date = ?',
      whereArgs: [group.id, date],
      orderBy: 'is_exceptional ASC',
      limit: 1,
    );
    if (rows.isNotEmpty) return QuranSession.fromMap(rows.first);
    return createExceptionalSession(
      actor: actor,
      actorTeacherId: actorTeacherId,
      group: group,
      sessionDate: date,
      startTime: group.startTime,
      endTime: group.endTime,
      title: 'حصة ${group.name}',
    );
  }

  Future<List<QuranSession>> getSessionsInRange({
    required AppUser actor,
    String? actorTeacherId,
    required String startDate,
    required String endDate,
    String? groupId,
  }) async {
    final db = await _db;
    final whereParts = ['session_date >= ?', 'session_date <= ?'];
    final args = <dynamic>[startDate, endDate];

    if (actor.isTeacher) {
      if (actorTeacherId == null) return [];
      whereParts.add('teacher_id = ?');
      args.add(actorTeacherId);
    } else if (actor.isParent) {
      final parent = await getParentByUserId(actor.id);
      if (parent == null) return [];
      final students = await getStudentsForParent(parent.id);
      final gIds = students.map((s) => s.currentGroupId).whereType<String>().toSet().toList();
      if (gIds.isEmpty) return [];
      whereParts.add('group_id IN (${List.filled(gIds.length, '?').join(',')})');
      args.addAll(gIds);
    }
    if (groupId != null) {
      whereParts.add('group_id = ?');
      args.add(groupId);
    }

    final rows = await db.query(
      'Sessions',
      where: whereParts.join(' AND '),
      whereArgs: args,
      orderBy: 'session_date ASC, start_time ASC',
    );
    return rows.map(QuranSession.fromMap).toList();
  }

  Future<List<ScheduleConflict>> detectSessionConflicts({
    required String teacherId,
    required String sessionDate,
    required String startTime,
    required String endTime,
    String? excludeSessionId,
  }) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT s.*, g.name as group_name FROM Sessions s
      LEFT JOIN Groups g ON g.id = s.group_id
      WHERE s.teacher_id = ? AND s.session_date = ? AND s.status IN ('scheduled','postponed')
    ''', [teacherId, sessionDate]);
    final conflicts = <ScheduleConflict>[];
    for (final r in rows) {
      if (excludeSessionId != null && r['id'] == excludeSessionId) continue;
      final st = r['start_time'] as String;
      final et = r['end_time'] as String;
      if (AppDateUtils.rangesOverlap(startTime, endTime, st, et)) {
        conflicts.add(ScheduleConflict(
          conflictingGroupName: (r['group_name'] as String?) ?? 'حلقة أخرى',
          date: sessionDate,
          startTime: st,
          endTime: et,
        ));
      }
    }
    return conflicts;
  }

  // ===================== ATTENDANCE =====================

  Future<void> markAttendance({
    required AppUser actor,
    required String? actorTeacherId,
    required String sessionId,
    required String groupId,
    required String studentId,
    required String teacherId,
    required String status,
    String? attendanceDate,
    String? note,
  }) async {
    SecurityService.requireTeacherAccess(
      actor: actor,
      actorTeacherId: actorTeacherId,
      targetTeacherId: teacherId,
    );
    final db = await _db;
    final now = _now();
    final date = attendanceDate ?? AppDateUtils.todayIso();

    final existing = await db.query(
      'Attendance',
      where: 'session_id = ? AND student_id = ?',
      whereArgs: [sessionId, studentId],
      limit: 1,
    );
    final id = existing.isNotEmpty ? existing.first['id'] as String : _newId();
    final rec = AttendanceRecord(
      id: id,
      sessionId: sessionId,
      groupId: groupId,
      studentId: studentId,
      teacherId: teacherId,
      status: status,
      note: note?.trim(),
      attendanceDate: date,
      createdBy: actor.id,
      createdAt: existing.isNotEmpty ? existing.first['created_at'] as String : now,
      updatedAt: now,
    );

    await db.transaction((txn) async {
      await txn.insert('Attendance', rec.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'mark_attendance',
        entityType: 'Attendance',
        entityId: rec.id,
        summary: 'تسجيل حضور (${AppConstants.attendanceLabel(status)}) بتاريخ $date',
        payload: rec.toMap(),
      );
    });

    // Check frequent absence alert (3+ unexcused absences in last 30 days)
    if (status == AppConstants.attAbsentUnexcused) {
      await _checkFrequentAbsenceAlert(studentId: studentId, teacherId: teacherId);
    }
  }

  Future<void> _checkFrequentAbsenceAlert({
    required String studentId,
    required String teacherId,
  }) async {
    final db = await _db;
    final since = AppDateUtils.isoDate(AppDateUtils.nowCairo().subtract(const Duration(days: 30)));
    final res = await db.rawQuery('''
      SELECT COUNT(*) as c FROM Attendance
      WHERE student_id = ? AND status = 'absent_unexcused' AND attendance_date >= ?
    ''', [studentId, since]);
    final count = Sqflite.firstIntValue(res) ?? 0;
    if (count >= 3) {
      final sRows = await db.query('Students', where: 'id = ?', whereArgs: [studentId], limit: 1);
      final tRows = await db.query('Teachers', where: 'id = ?', whereArgs: [teacherId], limit: 1);
      if (sRows.isEmpty || tRows.isEmpty) return;
      final sName = sRows.first['full_name'] as String;
      final userId = tRows.first['user_id'] as String;
      final now = _now();
      await db.insert('Notifications', {
        'id': _newId(),
        'user_id': userId,
        'title': 'تنبيه غياب متكرر',
        'body': 'الطالب $sName تغيّب بدون عذر $count مرات خلال آخر 30 يومًا. يُنصح بالتواصل مع ولي الأمر.',
        'notification_type': 'frequent_absence',
        'related_id': studentId,
        'scheduled_at': now,
        'is_read': 0,
        'created_at': now,
      });
    }
  }

  Future<Map<String, AttendanceRecord>> getAttendanceForSession(String sessionId) async {
    final db = await _db;
    final rows = await db.query('Attendance', where: 'session_id = ?', whereArgs: [sessionId]);
    return {for (final r in rows) r['student_id'] as String: AttendanceRecord.fromMap(r)};
  }

  Future<List<AttendanceRecord>> getStudentAttendance({
    required AppUser actor,
    required String? actorTeacherId,
    required String studentId,
  }) async {
    await getStudentById(actor: actor, actorTeacherId: actorTeacherId, studentId: studentId);
    final db = await _db;
    final rows = await db.query(
      'Attendance',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'attendance_date DESC',
    );
    return rows.map(AttendanceRecord.fromMap).toList();
  }

  Future<double> getMonthlyAttendanceRate(String studentId, int year, int month) async {
    final db = await _db;
    final prefix = '$year-${month.toString().padLeft(2, '0')}';
    final rows = await db.query(
      'Attendance',
      where: "student_id = ? AND attendance_date LIKE ?",
      whereArgs: [studentId, '$prefix%'],
    );
    if (rows.isEmpty) return 0;
    final attended = rows.where((r) => r['status'] == 'present' || r['status'] == 'late').length;
    return (attended / rows.length) * 100.0;
  }

  // ===================== MEMORIZATION & REVISION =====================

  Future<MemorizationRecord> addMemorizationRecord({
    required AppUser actor,
    required String? actorTeacherId,
    required String studentId,
    required String groupId,
    String? sessionId,
    required int surahNumber,
    required int ayahFrom,
    required int ayahTo,
    String? recordDate,
    required double score,
    int mistakesCount = 0,
    required String masteryLevel,
    String? notes,
  }) async {
    final student = await getStudentById(
      actor: actor,
      actorTeacherId: actorTeacherId,
      studentId: studentId,
    );
    if (student == null) throw StateError('الطالب غير موجود.');
    final surah = QuranData.getSurah(surahNumber);
    final from = ayahFrom.clamp(1, surah.ayahCount);
    final to = ayahTo.clamp(from, surah.ayahCount);
    final count = to - from + 1;
    final now = _now();
    final rec = MemorizationRecord(
      id: _newId(),
      studentId: studentId,
      teacherId: actorTeacherId ?? student.currentTeacherId ?? '',
      groupId: groupId,
      sessionId: sessionId,
      surahNumber: surahNumber,
      ayahFrom: from,
      ayahTo: to,
      ayahCount: count,
      recordDate: recordDate ?? AppDateUtils.todayIso(),
      score: score.clamp(0, 10),
      mistakesCount: mistakesCount < 0 ? 0 : mistakesCount,
      masteryLevel: masteryLevel,
      notes: notes?.trim(),
      createdBy: actor.id,
      createdAt: now,
      updatedAt: now,
    );

    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert('MemorizationRecords', rec.toMap());
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'add_memorization',
        entityType: 'MemorizationRecords',
        entityId: rec.id,
        summary: 'تسجيل حفظ: سورة ${surah.name} ($from-$to) للطالب ${student.fullName}',
        payload: rec.toMap(),
      );
    });

    await _recalculateStudentQuranSnapshot(studentId);
    return rec;
  }

  Future<RevisionRecord> addRevisionRecord({
    required AppUser actor,
    required String? actorTeacherId,
    required String studentId,
    required String groupId,
    String? sessionId,
    required int surahNumber,
    required int ayahFrom,
    required int ayahTo,
    String? recordDate,
    required double score,
    String? weakPoints,
    String? partsToRepeat,
    bool needsIntensiveReview = false,
    String? notes,
  }) async {
    final student = await getStudentById(
      actor: actor,
      actorTeacherId: actorTeacherId,
      studentId: studentId,
    );
    if (student == null) throw StateError('الطالب غير موجود.');
    final surah = QuranData.getSurah(surahNumber);
    final from = ayahFrom.clamp(1, surah.ayahCount);
    final to = ayahTo.clamp(from, surah.ayahCount);
    final count = to - from + 1;
    final now = _now();
    final rec = RevisionRecord(
      id: _newId(),
      studentId: studentId,
      teacherId: actorTeacherId ?? student.currentTeacherId ?? '',
      groupId: groupId,
      sessionId: sessionId,
      surahNumber: surahNumber,
      ayahFrom: from,
      ayahTo: to,
      ayahCount: count,
      recordDate: recordDate ?? AppDateUtils.todayIso(),
      score: score.clamp(0, 10),
      weakPoints: weakPoints?.trim(),
      partsToRepeat: partsToRepeat?.trim(),
      needsIntensiveReview: needsIntensiveReview,
      notes: notes?.trim(),
      createdBy: actor.id,
      createdAt: now,
      updatedAt: now,
    );

    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert('RevisionRecords', rec.toMap());
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'add_revision',
        entityType: 'RevisionRecords',
        entityId: rec.id,
        summary: 'تسجيل مراجعة: سورة ${surah.name} ($from-$to) للطالب ${student.fullName}',
        payload: rec.toMap(),
      );
    });

    await _recalculateStudentQuranSnapshot(studentId);
    return rec;
  }

  /// Recomputes exact memorized ayah count & last surah/ayah from ALL historical records.
  Future<void> _recalculateStudentQuranSnapshot(String studentId) async {
    final db = await _db;
    final mRows = await db.query(
      'MemorizationRecords',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'record_date DESC, created_at DESC',
    );
    final rRows = await db.query(
      'RevisionRecords',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'record_date DESC, created_at DESC',
    );
    final memRecs = mRows.map(MemorizationRecord.fromMap).toList();
    final revRecs = rRows.map(RevisionRecord.fromMap).toList();
    final summary = QuranProgressService.compute(memRecords: memRecs, revRecords: revRecs);

    final lastSurah = memRecs.isNotEmpty ? memRecs.first.surahNumber : null;
    final lastAyah = memRecs.isNotEmpty ? memRecs.first.ayahTo : null;

    await db.update(
      'Students',
      {
        'memorized_ayahs_count': summary.totalMemorizedAyahs,
        'last_surah_number': lastSurah,
        'last_ayah_number': lastAyah,
        'updated_at': _now(),
      },
      where: 'id = ?',
      whereArgs: [studentId],
    );
  }

  Future<List<MemorizationRecord>> getStudentMemorizationRecords({
    required AppUser actor,
    required String? actorTeacherId,
    required String studentId,
  }) async {
    await getStudentById(actor: actor, actorTeacherId: actorTeacherId, studentId: studentId);
    final db = await _db;
    final rows = await db.query(
      'MemorizationRecords',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'record_date DESC, created_at DESC',
    );
    return rows.map(MemorizationRecord.fromMap).toList();
  }

  Future<List<RevisionRecord>> getStudentRevisionRecords({
    required AppUser actor,
    required String? actorTeacherId,
    required String studentId,
  }) async {
    await getStudentById(actor: actor, actorTeacherId: actorTeacherId, studentId: studentId);
    final db = await _db;
    final rows = await db.query(
      'RevisionRecords',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'record_date DESC, created_at DESC',
    );
    return rows.map(RevisionRecord.fromMap).toList();
  }

  Future<QuranAchievementSummary> getStudentQuranProgress({
    required AppUser actor,
    required String? actorTeacherId,
    required String studentId,
  }) async {
    final mem = await getStudentMemorizationRecords(
      actor: actor,
      actorTeacherId: actorTeacherId,
      studentId: studentId,
    );
    final rev = await getStudentRevisionRecords(
      actor: actor,
      actorTeacherId: actorTeacherId,
      studentId: studentId,
    );
    return QuranProgressService.compute(memRecords: mem, revRecords: rev);
  }

  // ===================== EVALUATIONS =====================

  Future<TajweedAssessment> addAssessment({
    required AppUser actor,
    required String? actorTeacherId,
    required String studentId,
    required String groupId,
    String? sessionId,
    String? assessmentDate,
    required int memorizationQuality,
    required int revisionMastery,
    required int tajweedRules,
    required int articulationPoints,
    required int focus,
    required int commitment,
    required int interaction,
    String? notes,
  }) async {
    final student = await getStudentById(
      actor: actor,
      actorTeacherId: actorTeacherId,
      studentId: studentId,
    );
    if (student == null) throw StateError('الطالب غير موجود.');
    final avg = (memorizationQuality +
            revisionMastery +
            tajweedRules +
            articulationPoints +
            focus +
            commitment +
            interaction) /
        7.0;
    final now = _now();
    final a = TajweedAssessment(
      id: _newId(),
      studentId: studentId,
      teacherId: actorTeacherId ?? student.currentTeacherId ?? '',
      groupId: groupId,
      sessionId: sessionId,
      assessmentDate: assessmentDate ?? AppDateUtils.todayIso(),
      memorizationQuality: memorizationQuality.clamp(1, 5),
      revisionMastery: revisionMastery.clamp(1, 5),
      tajweedRules: tajweedRules.clamp(1, 5),
      articulationPoints: articulationPoints.clamp(1, 5),
      focus: focus.clamp(1, 5),
      commitment: commitment.clamp(1, 5),
      interaction: interaction.clamp(1, 5),
      averageScore: double.parse(avg.toStringAsFixed(2)),
      notes: notes?.trim(),
      createdBy: actor.id,
      createdAt: now,
      updatedAt: now,
    );
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert('TajweedAssessments', a.toMap());
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'add_assessment',
        entityType: 'TajweedAssessments',
        entityId: a.id,
        summary: 'تقييم الطالب ${student.fullName} بمتوسط ${a.averageScore}/5',
        payload: a.toMap(),
      );
    });
    return a;
  }

  Future<List<TajweedAssessment>> getStudentAssessments({
    required AppUser actor,
    required String? actorTeacherId,
    required String studentId,
  }) async {
    await getStudentById(actor: actor, actorTeacherId: actorTeacherId, studentId: studentId);
    final db = await _db;
    final rows = await db.query(
      'TajweedAssessments',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'assessment_date DESC, created_at DESC',
    );
    return rows.map(TajweedAssessment.fromMap).toList();
  }

  // ===================== ASSIGNMENTS =====================

  Future<Assignment> createAssignment({
    required AppUser actor,
    required String? actorTeacherId,
    required String title,
    required String details,
    required String assignmentType,
    required String scope, // student, group
    String? studentId,
    String? groupId,
    required String teacherId,
    String? assignedDate,
    required String dueDate,
    String? notes,
  }) async {
    SecurityService.requireTeacherAccess(
      actor: actor,
      actorTeacherId: actorTeacherId,
      targetTeacherId: teacherId,
    );
    final now = _now();
    final a = Assignment(
      id: _newId(),
      title: title.trim(),
      details: details.trim(),
      assignmentType: assignmentType,
      scope: scope,
      studentId: studentId,
      groupId: groupId,
      teacherId: teacherId,
      assignedDate: assignedDate ?? AppDateUtils.todayIso(),
      dueDate: dueDate,
      status: AppConstants.assignNotStarted,
      notes: notes?.trim(),
      createdBy: actor.id,
      createdAt: now,
      updatedAt: now,
    );
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert('Assignments', a.toMap());
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'create_assignment',
        entityType: 'Assignments',
        entityId: a.id,
        summary: 'إضافة واجب: ${a.title}',
        payload: a.toMap(),
      );
    });
    return a;
  }

  Future<void> updateAssignmentStatus({
    required AppUser actor,
    required String? actorTeacherId,
    required Assignment assignment,
    required String newStatus,
  }) async {
    SecurityService.requireTeacherAccess(
      actor: actor,
      actorTeacherId: actorTeacherId,
      targetTeacherId: assignment.teacherId,
    );
    final db = await _db;
    final now = _now();
    await db.transaction((txn) async {
      await txn.update(
        'Assignments',
        {'status': newStatus, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [assignment.id],
      );
      if (assignment.studentId != null) {
        await txn.insert(
          'AssignmentSubmissions',
          {
            'id': _newId(),
            'assignment_id': assignment.id,
            'student_id': assignment.studentId,
            'status': newStatus,
            'submitted_at': newStatus == AppConstants.assignCompleted ? now : null,
            'teacher_note': null,
            'created_by': actor.id,
            'created_at': now,
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await _logAuditAndSync(
        txn,
        actor: actor,
        action: 'update_assignment_status',
        entityType: 'Assignments',
        entityId: assignment.id,
        summary: 'تحديث حالة الواجب "${assignment.title}" إلى ${AppConstants.assignmentStatusLabel(newStatus)}',
      );
    });
  }

  Future<List<Assignment>> getAssignments({
    required AppUser actor,
    String? actorTeacherId,
    String? studentId,
    String? groupId,
  }) async {
    final db = await _db;
    final today = AppDateUtils.todayIso();
    // Auto-flag overdue non-completed assignments
    await db.rawUpdate('''
      UPDATE Assignments
      SET status = 'late'
      WHERE status IN ('not_started','in_progress') AND due_date < ?
    ''', [today]);

    final whereParts = <String>[];
    final args = <dynamic>[];

    if (actor.isTeacher && actorTeacherId != null) {
      whereParts.add('teacher_id = ?');
      args.add(actorTeacherId);
    }
    if (studentId != null && groupId != null) {
      whereParts.add('(student_id = ? OR (scope = ? AND group_id = ?))');
      args.addAll([studentId, 'group', groupId]);
    } else if (studentId != null) {
      whereParts.add('student_id = ?');
      args.add(studentId);
    } else if (groupId != null) {
      whereParts.add('group_id = ?');
      args.add(groupId);
    }

    final rows = await db.query(
      'Assignments',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'due_date ASC',
    );
    return rows.map(Assignment.fromMap).toList();
  }

  // ===================== NOTIFICATIONS & ALERTS =====================

  Future<void> refreshSmartNotifications({
    required AppUser actor,
    String? actorTeacherId,
  }) async {
    final db = await _db;
    final nowCairo = AppDateUtils.nowCairo();
    final today = AppDateUtils.isoDate(nowCairo);
    final now = _now();

    // Helper to avoid duplicating identical alerts today
    Future<void> addOnce(String type, String relatedId, String title, String body) async {
      final exists = await db.rawQuery('''
        SELECT COUNT(*) as c FROM Notifications
        WHERE notification_type = ? AND related_id = ? AND created_at LIKE ?
      ''', [type, relatedId, '$today%']);
      if ((Sqflite.firstIntValue(exists) ?? 0) > 0) return;
      await db.insert('Notifications', {
        'id': _newId(),
        'user_id': actor.id,
        'title': title,
        'body': body,
        'notification_type': type,
        'related_id': relatedId,
        'scheduled_at': now,
        'is_read': 0,
        'created_at': now,
      });
      await NotificationService.showNow(
        id: (type + relatedId).hashCode.abs() % 100000,
        title: title,
        body: body,
      );
    }

    // 1. Overdue assignments
    final lateWhere = actor.isTeacher && actorTeacherId != null
        ? "status = 'late' AND teacher_id = ?"
        : "status = 'late'";
    final lateArgs = actor.isTeacher && actorTeacherId != null ? [actorTeacherId] : [];
    final lateAssignments = await db.query('Assignments', where: lateWhere, whereArgs: lateArgs);
    if (lateAssignments.isNotEmpty) {
      await addOnce(
        'overdue_assignments',
        actor.id,
        'واجبات متأخرة تحتاج للمتابعة',
        'يوجد ${lateAssignments.length} واجب متأخر لم يُكتمل بعد.',
      );
    }

    // 2. Completed/past today sessions without attendance recorded
    final todaySessions = await getSessionsInRange(
      actor: actor,
      actorTeacherId: actorTeacherId,
      startDate: today,
      endDate: today,
    );
    for (final s in todaySessions) {
      final endMin = AppDateUtils.timeToMinutes(s.endTime);
      final curMin = nowCairo.hour * 60 + nowCairo.minute;
      if (s.status == AppConstants.sessionScheduled && curMin > endMin) {
        final attRes = await db.rawQuery(
          'SELECT COUNT(*) as c FROM Attendance WHERE session_id = ?',
          [s.id],
        );
        if ((Sqflite.firstIntValue(attRes) ?? 0) == 0) {
          await addOnce(
            'missed_attendance',
            s.id,
            'لم يُسجَّل حضور حصة منتهية',
            'انتهى موعد "${s.title}" ولم يتم تسجيل الحضور والغياب بعد.',
          );
        }
      }
    }

    // 3. End-of-month monthly report reminder (day >= 26)
    if (nowCairo.day >= 26) {
      await addOnce(
        'monthly_report_reminder',
        '${nowCairo.year}-${nowCairo.month}',
        'تذكير بالتقارير الشهرية',
        'اقترب نهاية شهر ${AppConstants.monthName(nowCairo.month)}، يمكنك مراجعة وإصدار التقارير الشهرية للطلاب الآن.',
      );
    }
  }

  Future<List<AppNotification>> getNotifications({required AppUser actor}) async {
    final db = await _db;
    final rows = actor.isAdmin
        ? await db.query('Notifications', orderBy: 'created_at DESC', limit: 60)
        : await db.query(
            'Notifications',
            where: 'user_id = ? OR user_id IS NULL',
            whereArgs: [actor.id],
            orderBy: 'created_at DESC',
            limit: 60,
          );
    return rows.map(AppNotification.fromMap).toList();
  }

  Future<void> markNotificationRead(String id) async {
    final db = await _db;
    await db.update('Notifications', {'is_read': 1}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markAllNotificationsRead(AppUser actor) async {
    final db = await _db;
    if (actor.isAdmin) {
      await db.update('Notifications', {'is_read': 1});
    } else {
      await db.update('Notifications', {'is_read': 1}, where: 'user_id = ?', whereArgs: [actor.id]);
    }
  }

  // ===================== DASHBOARDS & ANALYTICS =====================

  Future<AdminDashboardStats> getAdminDashboardStats({required AppUser actor}) async {
    SecurityService.requireAdmin(actor);
    final db = await _db;
    final now = AppDateUtils.nowCairo();
    final today = AppDateUtils.isoDate(now);
    final monthPrefix = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    Future<int> countQuery(String sql, [List<Object?>? args]) async =>
        Sqflite.firstIntValue(await db.rawQuery(sql, args)) ?? 0;

    final totalTeachers = await countQuery('SELECT COUNT(*) FROM Teachers');
    final activeTeachers = await countQuery('SELECT COUNT(*) FROM Teachers WHERE is_active = 1');
    final totalStudents = await countQuery('SELECT COUNT(*) FROM Students WHERE is_active = 1');
    final totalGroups = await countQuery('SELECT COUNT(*) FROM Groups');
    final activeGroups = await countQuery("SELECT COUNT(*) FROM Groups WHERE status = 'active'");
    final pausedGroups = await countQuery("SELECT COUNT(*) FROM Groups WHERE status = 'paused'");
    final todaySessions = await countQuery(
      "SELECT COUNT(*) FROM Sessions WHERE session_date = ? AND status != 'cancelled'",
      [today],
    );
    final presentToday = await countQuery(
      "SELECT COUNT(*) FROM Attendance WHERE attendance_date = ? AND status = 'present'",
      [today],
    );
    final absentToday = await countQuery(
      "SELECT COUNT(*) FROM Attendance WHERE attendance_date = ? AND status IN ('absent_excused','absent_unexcused')",
      [today],
    );
    final lateToday = await countQuery(
      "SELECT COUNT(*) FROM Attendance WHERE attendance_date = ? AND status = 'late'",
      [today],
    );
    final newMemMonth = await countQuery(
      'SELECT COALESCE(SUM(ayah_count), 0) FROM MemorizationRecords WHERE record_date LIKE ?',
      ['$monthPrefix%'],
    );
    final revMonth = await countQuery(
      'SELECT COALESCE(SUM(ayah_count), 0) FROM RevisionRecords WHERE record_date LIKE ?',
      ['$monthPrefix%'],
    );
    final monthAttTotal = await countQuery(
      'SELECT COUNT(*) FROM Attendance WHERE attendance_date LIKE ?',
      ['$monthPrefix%'],
    );
    final monthAttPresent = await countQuery(
      "SELECT COUNT(*) FROM Attendance WHERE attendance_date LIKE ? AND status IN ('present','late')",
      ['$monthPrefix%'],
    );
    final overdueAssignments = await countQuery("SELECT COUNT(*) FROM Assignments WHERE status = 'late'");
    final pendingSync = await countQuery(
      "SELECT COUNT(*) FROM SyncQueue WHERE sync_status IN ('pending','failed')",
    );
    final unreadAlerts = await countQuery('SELECT COUNT(*) FROM Notifications WHERE is_read = 0');

    return AdminDashboardStats(
      totalTeachers: totalTeachers,
      activeTeachers: activeTeachers,
      totalStudents: totalStudents,
      totalGroups: totalGroups,
      activeGroups: activeGroups,
      pausedGroups: pausedGroups,
      todaySessionsCount: todaySessions,
      presentToday: presentToday,
      absentToday: absentToday,
      lateToday: lateToday,
      totalNewMemAyahsThisMonth: newMemMonth,
      totalRevisionAyahsThisMonth: revMonth,
      monthlyAttendanceRate: monthAttTotal == 0 ? 0 : (monthAttPresent / monthAttTotal) * 100,
      overdueAssignmentsCount: overdueAssignments,
      pendingSyncCount: pendingSync,
      alertsCount: unreadAlerts,
    );
  }

  Future<TeacherDashboardStats> getTeacherDashboardStats({
    required AppUser actor,
    required String teacherId,
  }) async {
    SecurityService.requireTeacherAccess(
      actor: actor,
      actorTeacherId: teacherId,
      targetTeacherId: teacherId,
    );
    final db = await _db;
    final now = AppDateUtils.nowCairo();
    final today = AppDateUtils.isoDate(now);
    final since30 = AppDateUtils.isoDate(now.subtract(const Duration(days: 30)));

    final groups = await getGroups(actor: actor, actorTeacherId: teacherId);
    final students = await getStudents(actor: actor, actorTeacherId: teacherId);
    final todaySessions = await getSessionsInRange(
      actor: actor,
      actorTeacherId: teacherId,
      startDate: today,
      endDate: today,
    );

    final curMin = now.hour * 60 + now.minute;
    QuranSession? nextSession;
    for (final s in todaySessions) {
      if (s.status == AppConstants.sessionScheduled && AppDateUtils.timeToMinutes(s.endTime) >= curMin) {
        nextSession = s;
        break;
      }
    }
    if (nextSession == null) {
      final upcoming = await getSessionsInRange(
        actor: actor,
        actorTeacherId: teacherId,
        startDate: AppDateUtils.isoDate(now.add(const Duration(days: 1))),
        endDate: AppDateUtils.isoDate(now.add(const Duration(days: 14))),
      );
      if (upcoming.isNotEmpty) nextSession = upcoming.first;
    }

    final pendingAssRes = await db.rawQuery('''
      SELECT COUNT(DISTINCT student_id) FROM Assignments
      WHERE teacher_id = ? AND status IN ('not_started','in_progress','late') AND student_id IS NOT NULL
    ''', [teacherId]);
    final overdueRes = await db.rawQuery('''
      SELECT COUNT(*) FROM Assignments WHERE teacher_id = ? AND status = 'late'
    ''', [teacherId]);

    final freqAbsRows = await db.rawQuery('''
      SELECT s.* FROM Students s
      INNER JOIN Attendance a ON a.student_id = s.id
      WHERE s.current_teacher_id = ? AND a.status = 'absent_unexcused' AND a.attendance_date >= ?
      GROUP BY s.id
      HAVING COUNT(a.id) >= 2
      ORDER BY COUNT(a.id) DESC
      LIMIT 10
    ''', [teacherId, since30]);

    final recentMemRows = await db.query(
      'MemorizationRecords',
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
      orderBy: 'record_date DESC, created_at DESC',
      limit: 6,
    );

    return TeacherDashboardStats(
      groupsCount: groups.length,
      studentsCount: students.length,
      todaySessions: todaySessions,
      nextSession: nextSession,
      studentsWithPendingAssignments: Sqflite.firstIntValue(pendingAssRes) ?? 0,
      frequentlyAbsentStudents: freqAbsRows.map(Student.fromMap).toList(),
      recentMemorizations: recentMemRows.map(MemorizationRecord.fromMap).toList(),
      overdueAssignmentsCount: Sqflite.firstIntValue(overdueRes) ?? 0,
    );
  }

  // ===================== MULTI-FILTER GLOBAL SEARCH =====================

  Future<List<Student>> searchStudentsAdvanced({
    required AppUser actor,
    String? actorTeacherId,
    required SearchFilter filter,
  }) async {
    final db = await _db;
    final joins = <String>[];
    final where = <String>[];
    final args = <dynamic>[];

    if (actor.isTeacher) {
      if (actorTeacherId == null) return [];
      where.add('s.current_teacher_id = ?');
      args.add(actorTeacherId);
    } else if (filter.teacherId != null && filter.teacherId!.isNotEmpty) {
      where.add('s.current_teacher_id = ?');
      args.add(filter.teacherId);
    }

    if (filter.groupId != null && filter.groupId!.isNotEmpty) {
      where.add('s.current_group_id = ?');
      args.add(filter.groupId);
    }
    if (filter.memorizationLevel != null && filter.memorizationLevel!.isNotEmpty) {
      where.add('s.memorization_level = ?');
      args.add(filter.memorizationLevel);
    }
    if (filter.query != null && filter.query!.trim().isNotEmpty) {
      final q = '%${filter.query!.trim()}%';
      where.add('(s.full_name LIKE ? OR s.phone LIKE ? OR s.parent_phone LIKE ? OR s.parent_name LIKE ?)');
      args.addAll([q, q, q, q]);
    }
    if (filter.surahNumber != null) {
      joins.add('INNER JOIN MemorizationRecords mr ON mr.student_id = s.id');
      where.add('mr.surah_number = ?');
      args.add(filter.surahNumber);
    }
    if ((filter.sessionDate?.isNotEmpty ?? false) || (filter.attendanceStatus?.isNotEmpty ?? false)) {
      joins.add('INNER JOIN Attendance at ON at.student_id = s.id');
      if (filter.sessionDate?.isNotEmpty ?? false) {
        where.add('at.attendance_date = ?');
        args.add(filter.sessionDate);
      }
      if (filter.attendanceStatus?.isNotEmpty ?? false) {
        where.add('at.status = ?');
        args.add(filter.attendanceStatus);
      }
    }
    if (filter.assignmentStatus != null && filter.assignmentStatus!.isNotEmpty) {
      joins.add('INNER JOIN Assignments asn ON asn.student_id = s.id');
      where.add('asn.status = ?');
      args.add(filter.assignmentStatus);
    }

    final sql = '''
      SELECT DISTINCT s.* FROM Students s
      ${joins.join(' ')}
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY s.full_name ASC
    ''';
    final rows = await db.rawQuery(sql, args);
    return rows.map(Student.fromMap).toList();
  }

  // ===================== AUDIT LOGS & SETTINGS =====================

  Future<List<AuditLog>> getAuditLogs({required AppUser actor, int limit = 100}) async {
    SecurityService.requireAdmin(actor);
    final db = await _db;
    final rows = await db.query('AuditLogs', orderBy: 'created_at DESC', limit: limit);
    return rows.map(AuditLog.fromMap).toList();
  }

  Future<String?> getSetting(String key) async {
    final db = await _db;
    final rows = await db.query('AppSettings', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting({
    required AppUser actor,
    required String key,
    required String value,
  }) async {
    final db = await _db;
    await db.insert(
      'AppSettings',
      {'key': key, 'value': value, 'updated_at': _now(), 'updated_by': actor.id},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ===================== MONTHLY REPORT PERSISTENCE =====================

  Future<MonthlyReport> generateAndSaveMonthlyReport({
    required AppUser actor,
    required String? actorTeacherId,
    required String studentId,
    required int year,
    required int month,
    bool isAutoGenerated = false,
    String? customStrengths,
    String? customImprovements,
    String? customRecommendations,
  }) async {
    final student = await getStudentById(
      actor: actor,
      actorTeacherId: actorTeacherId,
      studentId: studentId,
    );
    if (student == null) throw StateError('الطالب غير موجود.');
    final db = await _db;
    final prefix = '$year-${month.toString().padLeft(2, '0')}';

    final attRows = await db.query(
      'Attendance',
      where: 'student_id = ? AND attendance_date LIKE ?',
      whereArgs: [studentId, '$prefix%'],
    );
    final memRows = await db.query(
      'MemorizationRecords',
      where: 'student_id = ? AND record_date LIKE ?',
      whereArgs: [studentId, '$prefix%'],
    );
    final revRows = await db.query(
      'RevisionRecords',
      where: 'student_id = ? AND record_date LIKE ?',
      whereArgs: [studentId, '$prefix%'],
    );
    final evalRows = await db.query(
      'TajweedAssessments',
      where: 'student_id = ? AND assessment_date LIKE ?',
      whereArgs: [studentId, '$prefix%'],
    );
    final assRows = await db.query(
      'Assignments',
      where: '(student_id = ? OR (scope = ? AND group_id = ?)) AND assigned_date LIKE ?',
      whereArgs: [studentId, 'group', student.currentGroupId ?? '', '$prefix%'],
    );

    final present = attRows.where((r) => r['status'] == 'present').length;
    final absExc = attRows.where((r) => r['status'] == 'absent_excused').length;
    final absUnexc = attRows.where((r) => r['status'] == 'absent_unexcused').length;
    final late = attRows.where((r) => r['status'] == 'late').length;
    final totalAtt = attRows.length;
    final commitment = totalAtt == 0 ? 0.0 : ((present + late) / totalAtt) * 100.0;

    final newMemAyahs = memRows.fold<int>(0, (s, r) => s + ((r['ayah_count'] as int?) ?? 0));
    final revAyahs = revRows.fold<int>(0, (s, r) => s + ((r['ayah_count'] as int?) ?? 0));

    final surahDetails = <String>[];
    final seenSurahs = <int>{};
    for (final r in memRows) {
      final sn = r['surah_number'] as int;
      final af = r['ayah_from'] as int;
      final at = r['ayah_to'] as int;
      surahDetails.add('${QuranData.getSurahName(sn)} ($af-$at)');
      seenSurahs.add(sn);
    }

    final avgEval = evalRows.isEmpty
        ? 0.0
        : evalRows.fold<double>(0, (s, r) => s + (r['average_score'] as num).toDouble()) /
            evalRows.length;

    final completedAss = assRows.where((r) => r['status'] == 'completed').length;
    final lateAss = assRows.where((r) => r['status'] == 'late').length;

    // Auto-generated Arabic insights based on real data
    final autoStrengths = <String>[];
    final autoImprove = <String>[];
    final autoRec = <String>[];

    if (commitment >= 85) {
      autoStrengths.add('التزام ممتاز بالحضور في الموعد (${commitment.toStringAsFixed(0)}%)');
    } else if (totalAtt > 0 && commitment < 70) {
      autoImprove.add('العمل على رفع نسبة الالتزام والحضور');
    }
    if (newMemAyahs >= 30) {
      autoStrengths.add('إنجاز متميز في الحفظ الجديد ($newMemAyahs آية)');
    }
    if (avgEval >= 4.0) {
      autoStrengths.add('مستوى أداء وتجويد متقدم (${avgEval.toStringAsFixed(1)}/5)');
    } else if (evalRows.isNotEmpty && avgEval < 3.0) {
      autoImprove.add('تكثيف التدريب على أحكام التجويد ومخارج الحروف');
    }
    if (lateAss > 0) {
      autoImprove.add('متابعة تسليم الواجبات في موعدها ($lateAss واجب متأخر)');
    }
    if (revAyahs < newMemAyahs && newMemAyahs > 0) {
      autoRec.add('زيادة حصة المراجعة اليومية لتثبيت المحفوظ الجديد.');
    } else {
      autoRec.add('الاستمرار على خطة الحفظ والمراجعة اليومية بنفس الهمة.');
    }

    final now = _now();
    final existing = await db.query(
      'MonthlyReports',
      where: 'student_id = ? AND report_year = ? AND report_month = ?',
      whereArgs: [studentId, year, month],
      limit: 1,
    );
    final id = existing.isNotEmpty ? existing.first['id'] as String : _newId();

    final report = MonthlyReport(
      id: id,
      studentId: studentId,
      teacherId: student.currentTeacherId ?? actorTeacherId ?? '',
      groupId: student.currentGroupId ?? '',
      reportYear: year,
      reportMonth: month,
      totalSessions: totalAtt,
      presentCount: present,
      absentExcusedCount: absExc,
      absentUnexcusedCount: absUnexc,
      lateCount: late,
      commitmentRate: double.parse(commitment.toStringAsFixed(1)),
      newMemAyahs: newMemAyahs,
      revisionAyahs: revAyahs,
      surahsSummary: surahDetails.isEmpty ? 'لم يُسجَّل حفظ جديد خلال هذا الشهر' : surahDetails.join('، '),
      tajweedLevel: student.tajweedLevel,
      avgEvaluation: double.parse(avgEval.toStringAsFixed(2)),
      completedAssignments: completedAss,
      lateAssignments: lateAss,
      strengths: (customStrengths?.trim().isNotEmpty ?? false)
          ? customStrengths!.trim()
          : (autoStrengths.isEmpty ? 'استمرارية طيبة في متابعة الحلقة' : autoStrengths.join(' • ')),
      improvements: (customImprovements?.trim().isNotEmpty ?? false)
          ? customImprovements!.trim()
          : (autoImprove.isEmpty ? 'لا توجد ملاحظات جوهرية؛ يُنصح بالمواظبة' : autoImprove.join(' • ')),
      recommendations: (customRecommendations?.trim().isNotEmpty ?? false)
          ? customRecommendations!.trim()
          : autoRec.join(' '),
      isAutoGenerated: isAutoGenerated,
      generatedAt: now,
      createdBy: actor.id,
      createdAt: existing.isNotEmpty ? existing.first['created_at'] as String : now,
      updatedAt: now,
    );

    await db.insert('MonthlyReports', report.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    return report;
  }

  Future<List<MonthlyReport>> getStudentMonthlyReports(String studentId) async {
    final db = await _db;
    final rows = await db.query(
      'MonthlyReports',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'report_year DESC, report_month DESC',
    );
    return rows.map(MonthlyReport.fromMap).toList();
  }

  // ===================== GENERAL ANALYTICS =====================

  Future<List<Map<String, dynamic>>> getTeacherPerformanceStats(AppUser actor) async {
    SecurityService.requireAdmin(actor);
    final db = await _db;
    return db.rawQuery('''
      SELECT
        t.id,
        t.full_name,
        t.is_active,
        (SELECT COUNT(*) FROM Groups g WHERE g.teacher_id = t.id) as groups_count,
        (SELECT COUNT(*) FROM Students s WHERE s.current_teacher_id = t.id AND s.is_active = 1) as students_count,
        (SELECT COALESCE(SUM(m.ayah_count), 0) FROM MemorizationRecords m WHERE m.teacher_id = t.id) as total_mem_ayahs,
        (SELECT COUNT(*) FROM Attendance a WHERE a.teacher_id = t.id AND a.status IN ('present','late')) as present_count,
        (SELECT COUNT(*) FROM Attendance a WHERE a.teacher_id = t.id) as total_attendance,
        (SELECT COUNT(*) FROM Assignments asn WHERE asn.teacher_id = t.id AND asn.status = 'completed') as completed_assignments
      FROM Teachers t
      ORDER BY t.full_name ASC
    ''');
  }

  Future<List<Map<String, dynamic>>> getMonthlyTrendStats({
    required AppUser actor,
    String? actorTeacherId,
    int monthsBack = 6,
  }) async {
    final db = await _db;
    final now = AppDateUtils.nowCairo();
    final result = <Map<String, dynamic>>[];

    for (int i = monthsBack - 1; i >= 0; i--) {
      final dt = DateTime(now.year, now.month - i, 1);
      final prefix = '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
      final teacherCond = actor.isTeacher && actorTeacherId != null ? ' AND teacher_id = ?' : '';
      final args = actor.isTeacher && actorTeacherId != null
          ? ['$prefix%', actorTeacherId]
          : ['$prefix%'];

      final memSum = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT COALESCE(SUM(ayah_count), 0) FROM MemorizationRecords WHERE record_date LIKE ?$teacherCond',
            args,
          )) ??
          0;
      final revSum = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT COALESCE(SUM(ayah_count), 0) FROM RevisionRecords WHERE record_date LIKE ?$teacherCond',
            args,
          )) ??
          0;
      result.add({
        'label': AppConstants.monthName(dt.month),
        'year': dt.year,
        'month': dt.month,
        'mem_ayahs': memSum,
        'rev_ayahs': revSum,
      });
    }
    return result;
  }

  Future<int> getPendingSyncCount() async {
    final db = await _db;
    return Sqflite.firstIntValue(await db.rawQuery(
          "SELECT COUNT(*) FROM SyncQueue WHERE sync_status IN ('pending','failed')",
        )) ??
        0;
  }
}
