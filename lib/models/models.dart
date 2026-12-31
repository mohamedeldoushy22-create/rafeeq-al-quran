import 'dart:convert';

class AppUser {
  final String id;
  final String username;
  final String? email;
  final String fullName;
  final String? phone;
  final String passwordHash;
  final String passwordSalt;
  final String role; // admin, teacher, parent
  final bool isActive;
  final String createdAt;
  final String updatedAt;
  final String? lastLoginAt;

  const AppUser({
    required this.id,
    required this.username,
    this.email,
    required this.fullName,
    this.phone,
    required this.passwordHash,
    required this.passwordSalt,
    required this.role,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.lastLoginAt,
  });

  bool get isAdmin => role == 'admin';
  bool get isTeacher => role == 'teacher';
  bool get isParent => role == 'parent';

  Map<String, dynamic> toMap() => {
        'id': id,
        'username': username,
        'email': email,
        'full_name': fullName,
        'phone': phone,
        'password_hash': passwordHash,
        'password_salt': passwordSalt,
        'role': role,
        'is_active': isActive ? 1 : 0,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'last_login_at': lastLoginAt,
      };

  factory AppUser.fromMap(Map<String, dynamic> m) => AppUser(
        id: m['id'] as String,
        username: m['username'] as String,
        email: m['email'] as String?,
        fullName: m['full_name'] as String,
        phone: m['phone'] as String?,
        passwordHash: m['password_hash'] as String,
        passwordSalt: m['password_salt'] as String,
        role: m['role'] as String,
        isActive: (m['is_active'] as int? ?? 1) == 1,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
        lastLoginAt: m['last_login_at'] as String?,
      );
}

class Teacher {
  final String id;
  final String userId;
  final String fullName;
  final String phone;
  final String? email;
  final String? specialization;
  final bool canAddStudents;
  final String? notes;
  final bool isActive;
  final String? createdBy;
  final String createdAt;
  final String updatedAt;

  const Teacher({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.phone,
    this.email,
    this.specialization,
    this.canAddStudents = true,
    this.notes,
    this.isActive = true,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'full_name': fullName,
        'phone': phone,
        'email': email,
        'specialization': specialization,
        'can_add_students': canAddStudents ? 1 : 0,
        'notes': notes,
        'is_active': isActive ? 1 : 0,
        'created_by': createdBy,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory Teacher.fromMap(Map<String, dynamic> m) => Teacher(
        id: m['id'] as String,
        userId: m['user_id'] as String,
        fullName: m['full_name'] as String,
        phone: (m['phone'] as String?) ?? '',
        email: m['email'] as String?,
        specialization: m['specialization'] as String?,
        canAddStudents: (m['can_add_students'] as int? ?? 1) == 1,
        notes: m['notes'] as String?,
        isActive: (m['is_active'] as int? ?? 1) == 1,
        createdBy: m['created_by'] as String?,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );
}

class ParentRecord {
  final String id;
  final String? userId;
  final String fullName;
  final String phone;
  final String? notes;
  final bool isActive;
  final String? createdBy;
  final String createdAt;
  final String updatedAt;

  const ParentRecord({
    required this.id,
    this.userId,
    required this.fullName,
    required this.phone,
    this.notes,
    this.isActive = true,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'full_name': fullName,
        'phone': phone,
        'notes': notes,
        'is_active': isActive ? 1 : 0,
        'created_by': createdBy,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory ParentRecord.fromMap(Map<String, dynamic> m) => ParentRecord(
        id: m['id'] as String,
        userId: m['user_id'] as String?,
        fullName: m['full_name'] as String,
        phone: (m['phone'] as String?) ?? '',
        notes: m['notes'] as String?,
        isActive: (m['is_active'] as int? ?? 1) == 1,
        createdBy: m['created_by'] as String?,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );
}

class ParentContactLog {
  final String id;
  final String? parentId;
  final String? studentId;
  final String? teacherId;
  final String channel;
  final String messageType;
  final String messagePreview;
  final String confirmedStatus; // opened_share, confirmed_sent, cancelled
  final String createdAt;

  const ParentContactLog({
    required this.id,
    this.parentId,
    this.studentId,
    this.teacherId,
    required this.channel,
    required this.messageType,
    required this.messagePreview,
    required this.confirmedStatus,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'parent_id': parentId,
        'student_id': studentId,
        'teacher_id': teacherId,
        'channel': channel,
        'message_type': messageType,
        'message_preview': messagePreview,
        'confirmed_status': confirmedStatus,
        'created_at': createdAt,
      };

  factory ParentContactLog.fromMap(Map<String, dynamic> m) => ParentContactLog(
        id: m['id'] as String,
        parentId: m['parent_id'] as String?,
        studentId: m['student_id'] as String?,
        teacherId: m['teacher_id'] as String?,
        channel: m['channel'] as String,
        messageType: m['message_type'] as String,
        messagePreview: m['message_preview'] as String,
        confirmedStatus: m['confirmed_status'] as String,
        createdAt: m['created_at'] as String,
      );
}

class Student {
  final String id;
  final String fullName;
  final String? photoPath;
  final int age;
  final String phone;
  final String? parentId;
  final String? parentName;
  final String? parentPhone;
  final String studentType; // child, adult
  final String? currentTeacherId;
  final String? currentGroupId;
  final String joinDate;
  final String memorizationLevel;
  final String tajweedLevel;
  final int? lastSurahNumber;
  final int? lastAyahNumber;
  final int memorizedAyahsCount;
  final String? notes;
  final bool isActive;
  final String? createdBy;
  final String createdAt;
  final String updatedAt;

  const Student({
    required this.id,
    required this.fullName,
    this.photoPath,
    required this.age,
    required this.phone,
    this.parentId,
    this.parentName,
    this.parentPhone,
    required this.studentType,
    this.currentTeacherId,
    this.currentGroupId,
    required this.joinDate,
    required this.memorizationLevel,
    required this.tajweedLevel,
    this.lastSurahNumber,
    this.lastAyahNumber,
    this.memorizedAyahsCount = 0,
    this.notes,
    this.isActive = true,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  String get preferredContactPhone {
    if (studentType == 'child' && (parentPhone?.isNotEmpty ?? false)) {
      return parentPhone!;
    }
    if (phone.isNotEmpty) return phone;
    return parentPhone ?? '';
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'full_name': fullName,
        'photo_path': photoPath,
        'age': age,
        'phone': phone,
        'parent_id': parentId,
        'parent_name': parentName,
        'parent_phone': parentPhone,
        'student_type': studentType,
        'current_teacher_id': currentTeacherId,
        'current_group_id': currentGroupId,
        'join_date': joinDate,
        'memorization_level': memorizationLevel,
        'tajweed_level': tajweedLevel,
        'last_surah_number': lastSurahNumber,
        'last_ayah_number': lastAyahNumber,
        'memorized_ayahs_count': memorizedAyahsCount,
        'notes': notes,
        'is_active': isActive ? 1 : 0,
        'created_by': createdBy,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory Student.fromMap(Map<String, dynamic> m) => Student(
        id: m['id'] as String,
        fullName: m['full_name'] as String,
        photoPath: m['photo_path'] as String?,
        age: (m['age'] as int?) ?? 0,
        phone: (m['phone'] as String?) ?? '',
        parentId: m['parent_id'] as String?,
        parentName: m['parent_name'] as String?,
        parentPhone: m['parent_phone'] as String?,
        studentType: (m['student_type'] as String?) ?? 'child',
        currentTeacherId: m['current_teacher_id'] as String?,
        currentGroupId: m['current_group_id'] as String?,
        joinDate: m['join_date'] as String,
        memorizationLevel: (m['memorization_level'] as String?) ?? 'مبتدئ (جزء عمّ)',
        tajweedLevel: (m['tajweed_level'] as String?) ?? 'مبتدئ (نور البيان / القاعدة)',
        lastSurahNumber: m['last_surah_number'] as int?,
        lastAyahNumber: m['last_ayah_number'] as int?,
        memorizedAyahsCount: (m['memorized_ayahs_count'] as int?) ?? 0,
        notes: m['notes'] as String?,
        isActive: (m['is_active'] as int? ?? 1) == 1,
        createdBy: m['created_by'] as String?,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );
}

class QuranGroup {
  final String id;
  final String name;
  final String code;
  final String teacherId;
  final String groupType; // child, adult
  final String educationLevel;
  final List<int> daysOfWeek; // 1=Mon .. 7=Sun
  final String startTime; // HH:mm
  final String endTime; // HH:mm
  final int durationMinutes;
  final String? meetingLink;
  final String status; // active, paused, archived
  final String? notes;
  final String? createdBy;
  final String createdAt;
  final String updatedAt;

  const QuranGroup({
    required this.id,
    required this.name,
    required this.code,
    required this.teacherId,
    required this.groupType,
    required this.educationLevel,
    required this.daysOfWeek,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    this.meetingLink,
    this.status = 'active',
    this.notes,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'code': code,
        'teacher_id': teacherId,
        'group_type': groupType,
        'education_level': educationLevel,
        'days_of_week_json': jsonEncode(daysOfWeek),
        'start_time': startTime,
        'end_time': endTime,
        'duration_minutes': durationMinutes,
        'meeting_link': meetingLink,
        'status': status,
        'notes': notes,
        'created_by': createdBy,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory QuranGroup.fromMap(Map<String, dynamic> m) {
    List<int> days = [];
    try {
      final raw = jsonDecode((m['days_of_week_json'] as String?) ?? '[]');
      if (raw is List) {
        days = raw.map((e) => (e as num).toInt()).toList();
      }
    } catch (_) {}
    return QuranGroup(
      id: m['id'] as String,
      name: m['name'] as String,
      code: m['code'] as String,
      teacherId: m['teacher_id'] as String,
      groupType: (m['group_type'] as String?) ?? 'child',
      educationLevel: (m['education_level'] as String?) ?? '',
      daysOfWeek: days,
      startTime: (m['start_time'] as String?) ?? '17:00',
      endTime: (m['end_time'] as String?) ?? '18:00',
      durationMinutes: (m['duration_minutes'] as int?) ?? 60,
      meetingLink: m['meeting_link'] as String?,
      status: (m['status'] as String?) ?? 'active',
      notes: m['notes'] as String?,
      createdBy: m['created_by'] as String?,
      createdAt: m['created_at'] as String,
      updatedAt: m['updated_at'] as String,
    );
  }
}

class GroupStudentHistory {
  final String id;
  final String groupId;
  final String studentId;
  final String teacherId;
  final String joinedAt;
  final String? leftAt;
  final String status; // active, transferred, withdrawn
  final String? transferReason;
  final String? createdBy;
  final String createdAt;
  final String updatedAt;

  const GroupStudentHistory({
    required this.id,
    required this.groupId,
    required this.studentId,
    required this.teacherId,
    required this.joinedAt,
    this.leftAt,
    required this.status,
    this.transferReason,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'group_id': groupId,
        'student_id': studentId,
        'teacher_id': teacherId,
        'joined_at': joinedAt,
        'left_at': leftAt,
        'status': status,
        'transfer_reason': transferReason,
        'created_by': createdBy,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory GroupStudentHistory.fromMap(Map<String, dynamic> m) => GroupStudentHistory(
        id: m['id'] as String,
        groupId: m['group_id'] as String,
        studentId: m['student_id'] as String,
        teacherId: m['teacher_id'] as String,
        joinedAt: m['joined_at'] as String,
        leftAt: m['left_at'] as String?,
        status: m['status'] as String,
        transferReason: m['transfer_reason'] as String?,
        createdBy: m['created_by'] as String?,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );
}

class QuranSession {
  final String id;
  final String groupId;
  final String teacherId;
  final String title;
  final String sessionDate; // YYYY-MM-DD
  final String startTime; // HH:mm
  final String endTime; // HH:mm
  final int durationMinutes;
  final String timezone;
  final bool isExceptional;
  final bool isRescheduled;
  final String status; // scheduled, completed, postponed, cancelled
  final String? meetingLink;
  final String? notes;
  final String? createdBy;
  final String createdAt;
  final String updatedAt;

  const QuranSession({
    required this.id,
    required this.groupId,
    required this.teacherId,
    required this.title,
    required this.sessionDate,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    this.timezone = 'Africa/Cairo',
    this.isExceptional = false,
    this.isRescheduled = false,
    this.status = 'scheduled',
    this.meetingLink,
    this.notes,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'group_id': groupId,
        'teacher_id': teacherId,
        'title': title,
        'session_date': sessionDate,
        'start_time': startTime,
        'end_time': endTime,
        'duration_minutes': durationMinutes,
        'timezone': timezone,
        'is_exceptional': isExceptional ? 1 : 0,
        'is_rescheduled': isRescheduled ? 1 : 0,
        'status': status,
        'meeting_link': meetingLink,
        'notes': notes,
        'created_by': createdBy,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory QuranSession.fromMap(Map<String, dynamic> m) => QuranSession(
        id: m['id'] as String,
        groupId: m['group_id'] as String,
        teacherId: m['teacher_id'] as String,
        title: (m['title'] as String?) ?? '',
        sessionDate: m['session_date'] as String,
        startTime: m['start_time'] as String,
        endTime: m['end_time'] as String,
        durationMinutes: (m['duration_minutes'] as int?) ?? 60,
        timezone: (m['timezone'] as String?) ?? 'Africa/Cairo',
        isExceptional: (m['is_exceptional'] as int? ?? 0) == 1,
        isRescheduled: (m['is_rescheduled'] as int? ?? 0) == 1,
        status: (m['status'] as String?) ?? 'scheduled',
        meetingLink: m['meeting_link'] as String?,
        notes: m['notes'] as String?,
        createdBy: m['created_by'] as String?,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );
}

class AttendanceRecord {
  final String id;
  final String sessionId;
  final String groupId;
  final String studentId;
  final String teacherId;
  final String status; // present, absent_excused, absent_unexcused, late
  final String? note;
  final String attendanceDate;
  final String? createdBy;
  final String createdAt;
  final String updatedAt;

  const AttendanceRecord({
    required this.id,
    required this.sessionId,
    required this.groupId,
    required this.studentId,
    required this.teacherId,
    required this.status,
    this.note,
    required this.attendanceDate,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'session_id': sessionId,
        'group_id': groupId,
        'student_id': studentId,
        'teacher_id': teacherId,
        'status': status,
        'note': note,
        'attendance_date': attendanceDate,
        'created_by': createdBy,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory AttendanceRecord.fromMap(Map<String, dynamic> m) => AttendanceRecord(
        id: m['id'] as String,
        sessionId: m['session_id'] as String,
        groupId: m['group_id'] as String,
        studentId: m['student_id'] as String,
        teacherId: m['teacher_id'] as String,
        status: m['status'] as String,
        note: m['note'] as String?,
        attendanceDate: m['attendance_date'] as String,
        createdBy: m['created_by'] as String?,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );
}

class MemorizationRecord {
  final String id;
  final String studentId;
  final String teacherId;
  final String groupId;
  final String? sessionId;
  final int surahNumber;
  final int ayahFrom;
  final int ayahTo;
  final int ayahCount;
  final String recordDate;
  final double score; // 0..10
  final int mistakesCount;
  final String masteryLevel; // mastered, needs_consolidation, in_progress, needs_review
  final String? notes;
  final String? createdBy;
  final String createdAt;
  final String updatedAt;

  const MemorizationRecord({
    required this.id,
    required this.studentId,
    required this.teacherId,
    required this.groupId,
    this.sessionId,
    required this.surahNumber,
    required this.ayahFrom,
    required this.ayahTo,
    required this.ayahCount,
    required this.recordDate,
    required this.score,
    this.mistakesCount = 0,
    required this.masteryLevel,
    this.notes,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'student_id': studentId,
        'teacher_id': teacherId,
        'group_id': groupId,
        'session_id': sessionId,
        'surah_number': surahNumber,
        'ayah_from': ayahFrom,
        'ayah_to': ayahTo,
        'ayah_count': ayahCount,
        'record_date': recordDate,
        'score': score,
        'mistakes_count': mistakesCount,
        'mastery_level': masteryLevel,
        'notes': notes,
        'created_by': createdBy,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory MemorizationRecord.fromMap(Map<String, dynamic> m) => MemorizationRecord(
        id: m['id'] as String,
        studentId: m['student_id'] as String,
        teacherId: m['teacher_id'] as String,
        groupId: m['group_id'] as String,
        sessionId: m['session_id'] as String?,
        surahNumber: m['surah_number'] as int,
        ayahFrom: m['ayah_from'] as int,
        ayahTo: m['ayah_to'] as int,
        ayahCount: m['ayah_count'] as int,
        recordDate: m['record_date'] as String,
        score: (m['score'] as num).toDouble(),
        mistakesCount: (m['mistakes_count'] as int?) ?? 0,
        masteryLevel: m['mastery_level'] as String,
        notes: m['notes'] as String?,
        createdBy: m['created_by'] as String?,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );
}

class RevisionRecord {
  final String id;
  final String studentId;
  final String teacherId;
  final String groupId;
  final String? sessionId;
  final int surahNumber;
  final int ayahFrom;
  final int ayahTo;
  final int ayahCount;
  final String recordDate;
  final double score; // 0..10
  final String? weakPoints;
  final String? partsToRepeat;
  final bool needsIntensiveReview;
  final String? notes;
  final String? createdBy;
  final String createdAt;
  final String updatedAt;

  const RevisionRecord({
    required this.id,
    required this.studentId,
    required this.teacherId,
    required this.groupId,
    this.sessionId,
    required this.surahNumber,
    required this.ayahFrom,
    required this.ayahTo,
    required this.ayahCount,
    required this.recordDate,
    required this.score,
    this.weakPoints,
    this.partsToRepeat,
    this.needsIntensiveReview = false,
    this.notes,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'student_id': studentId,
        'teacher_id': teacherId,
        'group_id': groupId,
        'session_id': sessionId,
        'surah_number': surahNumber,
        'ayah_from': ayahFrom,
        'ayah_to': ayahTo,
        'ayah_count': ayahCount,
        'record_date': recordDate,
        'score': score,
        'weak_points': weakPoints,
        'parts_to_repeat': partsToRepeat,
        'needs_intensive_review': needsIntensiveReview ? 1 : 0,
        'notes': notes,
        'created_by': createdBy,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory RevisionRecord.fromMap(Map<String, dynamic> m) => RevisionRecord(
        id: m['id'] as String,
        studentId: m['student_id'] as String,
        teacherId: m['teacher_id'] as String,
        groupId: m['group_id'] as String,
        sessionId: m['session_id'] as String?,
        surahNumber: m['surah_number'] as int,
        ayahFrom: m['ayah_from'] as int,
        ayahTo: m['ayah_to'] as int,
        ayahCount: m['ayah_count'] as int,
        recordDate: m['record_date'] as String,
        score: (m['score'] as num).toDouble(),
        weakPoints: m['weak_points'] as String?,
        partsToRepeat: m['parts_to_repeat'] as String?,
        needsIntensiveReview: (m['needs_intensive_review'] as int? ?? 0) == 1,
        notes: m['notes'] as String?,
        createdBy: m['created_by'] as String?,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );
}

class TajweedAssessment {
  final String id;
  final String studentId;
  final String teacherId;
  final String groupId;
  final String? sessionId;
  final String assessmentDate;
  final int memorizationQuality; // 1..5
  final int revisionMastery; // 1..5
  final int tajweedRules; // 1..5
  final int articulationPoints; // 1..5
  final int focus; // 1..5
  final int commitment; // 1..5
  final int interaction; // 1..5
  final double averageScore;
  final String? notes;
  final String? createdBy;
  final String createdAt;
  final String updatedAt;

  const TajweedAssessment({
    required this.id,
    required this.studentId,
    required this.teacherId,
    required this.groupId,
    this.sessionId,
    required this.assessmentDate,
    required this.memorizationQuality,
    required this.revisionMastery,
    required this.tajweedRules,
    required this.articulationPoints,
    required this.focus,
    required this.commitment,
    required this.interaction,
    required this.averageScore,
    this.notes,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'student_id': studentId,
        'teacher_id': teacherId,
        'group_id': groupId,
        'session_id': sessionId,
        'assessment_date': assessmentDate,
        'memorization_quality': memorizationQuality,
        'revision_mastery': revisionMastery,
        'tajweed_rules': tajweedRules,
        'articulation_points': articulationPoints,
        'focus': focus,
        'commitment': commitment,
        'interaction': interaction,
        'average_score': averageScore,
        'notes': notes,
        'created_by': createdBy,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory TajweedAssessment.fromMap(Map<String, dynamic> m) => TajweedAssessment(
        id: m['id'] as String,
        studentId: m['student_id'] as String,
        teacherId: m['teacher_id'] as String,
        groupId: m['group_id'] as String,
        sessionId: m['session_id'] as String?,
        assessmentDate: m['assessment_date'] as String,
        memorizationQuality: m['memorization_quality'] as int,
        revisionMastery: m['revision_mastery'] as int,
        tajweedRules: m['tajweed_rules'] as int,
        articulationPoints: m['articulation_points'] as int,
        focus: m['focus'] as int,
        commitment: m['commitment'] as int,
        interaction: m['interaction'] as int,
        averageScore: (m['average_score'] as num).toDouble(),
        notes: m['notes'] as String?,
        createdBy: m['created_by'] as String?,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );
}

class Assignment {
  final String id;
  final String title;
  final String details;
  final String assignmentType;
  final String scope; // student, group
  final String? studentId;
  final String? groupId;
  final String teacherId;
  final String assignedDate;
  final String dueDate;
  final String status; // not_started, in_progress, completed, late
  final String? notes;
  final String? createdBy;
  final String createdAt;
  final String updatedAt;

  const Assignment({
    required this.id,
    required this.title,
    required this.details,
    required this.assignmentType,
    required this.scope,
    this.studentId,
    this.groupId,
    required this.teacherId,
    required this.assignedDate,
    required this.dueDate,
    required this.status,
    this.notes,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'details': details,
        'assignment_type': assignmentType,
        'scope': scope,
        'student_id': studentId,
        'group_id': groupId,
        'teacher_id': teacherId,
        'assigned_date': assignedDate,
        'due_date': dueDate,
        'status': status,
        'notes': notes,
        'created_by': createdBy,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory Assignment.fromMap(Map<String, dynamic> m) => Assignment(
        id: m['id'] as String,
        title: m['title'] as String,
        details: (m['details'] as String?) ?? '',
        assignmentType: m['assignment_type'] as String,
        scope: m['scope'] as String,
        studentId: m['student_id'] as String?,
        groupId: m['group_id'] as String?,
        teacherId: m['teacher_id'] as String,
        assignedDate: m['assigned_date'] as String,
        dueDate: m['due_date'] as String,
        status: m['status'] as String,
        notes: m['notes'] as String?,
        createdBy: m['created_by'] as String?,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );
}

class MonthlyReport {
  final String id;
  final String studentId;
  final String teacherId;
  final String groupId;
  final int reportYear;
  final int reportMonth;
  final int totalSessions;
  final int presentCount;
  final int absentExcusedCount;
  final int absentUnexcusedCount;
  final int lateCount;
  final double commitmentRate;
  final int newMemAyahs;
  final int revisionAyahs;
  final String surahsSummary;
  final String tajweedLevel;
  final double avgEvaluation;
  final int completedAssignments;
  final int lateAssignments;
  final String strengths;
  final String improvements;
  final String recommendations;
  final bool isAutoGenerated;
  final String generatedAt;
  final String? createdBy;
  final String createdAt;
  final String updatedAt;

  const MonthlyReport({
    required this.id,
    required this.studentId,
    required this.teacherId,
    required this.groupId,
    required this.reportYear,
    required this.reportMonth,
    required this.totalSessions,
    required this.presentCount,
    required this.absentExcusedCount,
    required this.absentUnexcusedCount,
    required this.lateCount,
    required this.commitmentRate,
    required this.newMemAyahs,
    required this.revisionAyahs,
    required this.surahsSummary,
    required this.tajweedLevel,
    required this.avgEvaluation,
    required this.completedAssignments,
    required this.lateAssignments,
    required this.strengths,
    required this.improvements,
    required this.recommendations,
    required this.isAutoGenerated,
    required this.generatedAt,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'student_id': studentId,
        'teacher_id': teacherId,
        'group_id': groupId,
        'report_year': reportYear,
        'report_month': reportMonth,
        'total_sessions': totalSessions,
        'present_count': presentCount,
        'absent_excused_count': absentExcusedCount,
        'absent_unexcused_count': absentUnexcusedCount,
        'late_count': lateCount,
        'commitment_rate': commitmentRate,
        'new_mem_ayahs': newMemAyahs,
        'revision_ayahs': revisionAyahs,
        'completed_surahs_json': surahsSummary,
        'tajweed_level': tajweedLevel,
        'avg_evaluation': avgEvaluation,
        'completed_assignments': completedAssignments,
        'late_assignments': lateAssignments,
        'strengths': strengths,
        'improvements': improvements,
        'recommendations': recommendations,
        'is_auto_generated': isAutoGenerated ? 1 : 0,
        'generated_at': generatedAt,
        'created_by': createdBy,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory MonthlyReport.fromMap(Map<String, dynamic> m) => MonthlyReport(
        id: m['id'] as String,
        studentId: m['student_id'] as String,
        teacherId: m['teacher_id'] as String,
        groupId: m['group_id'] as String,
        reportYear: m['report_year'] as int,
        reportMonth: m['report_month'] as int,
        totalSessions: m['total_sessions'] as int,
        presentCount: m['present_count'] as int,
        absentExcusedCount: m['absent_excused_count'] as int,
        absentUnexcusedCount: m['absent_unexcused_count'] as int,
        lateCount: m['late_count'] as int,
        commitmentRate: (m['commitment_rate'] as num).toDouble(),
        newMemAyahs: m['new_mem_ayahs'] as int,
        revisionAyahs: m['revision_ayahs'] as int,
        surahsSummary: (m['completed_surahs_json'] as String?) ?? '',
        tajweedLevel: (m['tajweed_level'] as String?) ?? '',
        avgEvaluation: (m['avg_evaluation'] as num).toDouble(),
        completedAssignments: m['completed_assignments'] as int,
        lateAssignments: m['late_assignments'] as int,
        strengths: (m['strengths'] as String?) ?? '',
        improvements: (m['improvements'] as String?) ?? '',
        recommendations: (m['recommendations'] as String?) ?? '',
        isAutoGenerated: (m['is_auto_generated'] as int? ?? 0) == 1,
        generatedAt: m['generated_at'] as String,
        createdBy: m['created_by'] as String?,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );
}

class AppNotification {
  final String id;
  final String? userId;
  final String title;
  final String body;
  final String notificationType;
  final String? relatedId;
  final String scheduledAt;
  final bool isRead;
  final String createdAt;

  const AppNotification({
    required this.id,
    this.userId,
    required this.title,
    required this.body,
    required this.notificationType,
    this.relatedId,
    required this.scheduledAt,
    this.isRead = false,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'body': body,
        'notification_type': notificationType,
        'related_id': relatedId,
        'scheduled_at': scheduledAt,
        'is_read': isRead ? 1 : 0,
        'created_at': createdAt,
      };

  factory AppNotification.fromMap(Map<String, dynamic> m) => AppNotification(
        id: m['id'] as String,
        userId: m['user_id'] as String?,
        title: m['title'] as String,
        body: m['body'] as String,
        notificationType: m['notification_type'] as String,
        relatedId: m['related_id'] as String?,
        scheduledAt: m['scheduled_at'] as String,
        isRead: (m['is_read'] as int? ?? 0) == 1,
        createdAt: m['created_at'] as String,
      );
}

class AuditLog {
  final String id;
  final String userId;
  final String userRole;
  final String action;
  final String entityType;
  final String entityId;
  final String summary;
  final String? metadataJson;
  final String createdAt;

  const AuditLog({
    required this.id,
    required this.userId,
    required this.userRole,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.summary,
    this.metadataJson,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'user_role': userRole,
        'action': action,
        'entity_type': entityType,
        'entity_id': entityId,
        'summary': summary,
        'metadata_json': metadataJson,
        'created_at': createdAt,
      };

  factory AuditLog.fromMap(Map<String, dynamic> m) => AuditLog(
        id: m['id'] as String,
        userId: m['user_id'] as String,
        userRole: m['user_role'] as String,
        action: m['action'] as String,
        entityType: m['entity_type'] as String,
        entityId: m['entity_id'] as String,
        summary: m['summary'] as String,
        metadataJson: m['metadata_json'] as String?,
        createdAt: m['created_at'] as String,
      );
}
