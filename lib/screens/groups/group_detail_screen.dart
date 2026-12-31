import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../core/data/quran_data.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../students/student_detail_screen.dart';

/// Ultra-fast daily session workflow inside a group:
/// 1. Open group -> students appear immediately
/// 2. 1-tap attendance toggle per student (حاضر / متأخر / غائب بعذر / غائب بدون عذر)
/// 3. Tap quick actions on any student to record Memorization, Revision, Evaluation, or Assignment
/// 4. Complete & save session in one tap!
class GroupDetailScreen extends StatefulWidget {
  final String groupId;
  final String? initialSessionId;

  const GroupDetailScreen({
    super.key,
    required this.groupId,
    this.initialSessionId,
  });

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  QuranGroup? _group;
  QuranSession? _session;
  List<Student> _students = [];
  Map<String, AttendanceRecord> _attendance = {};
  List<QuranSession> _pastSessions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final user = state.currentUser!;
    setState(() => _loading = true);
    try {
      final group = await state.repo.getGroupById(widget.groupId);
      if (group == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      QuranSession session;
      if (widget.initialSessionId != null) {
        final list = await state.repo.getSessionsInRange(
          actor: user,
          actorTeacherId: state.actorTeacherId,
          startDate: '2020-01-01',
          endDate: '2035-12-31',
          groupId: group.id,
        );
        session = list.firstWhere(
          (s) => s.id == widget.initialSessionId,
          orElse: () => list.first,
        );
      } else {
        session = await state.repo.getOrCreateTodaySession(
          actor: user,
          actorTeacherId: state.actorTeacherId,
          group: group,
        );
      }

      final students = await state.repo.getStudents(
        actor: user,
        actorTeacherId: state.actorTeacherId,
        groupId: group.id,
      );
      final att = await state.repo.getAttendanceForSession(session.id);
      final past = await state.repo.getSessionsInRange(
        actor: user,
        actorTeacherId: state.actorTeacherId,
        startDate: '2020-01-01',
        endDate: AppDateUtils.todayIso(),
        groupId: group.id,
      );

      if (mounted) {
        setState(() {
          _group = group;
          _session = session;
          _students = students;
          _attendance = att;
          _pastSessions = past.reversed.take(15).toList();
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showAppSnack(context, '$e', isError: true);
      }
    }
  }

  Future<void> _setAttendance(Student student, String status) async {
    final state = context.read<AppState>();
    await state.repo.markAttendance(
      actor: state.currentUser!,
      actorTeacherId: state.actorTeacherId,
      sessionId: _session!.id,
      groupId: _group!.id,
      studentId: student.id,
      teacherId: _group!.teacherId,
      status: status,
      attendanceDate: _session!.sessionDate,
    );
    final att = await state.repo.getAttendanceForSession(_session!.id);
    if (mounted) {
      setState(() => _attendance = att);
      state.notifyDataChanged();
    }
  }

  Future<void> _finishSession() async {
    final state = context.read<AppState>();
    final s = _session!;
    await state.repo.updateSession(
      actor: state.currentUser!,
      actorTeacherId: state.actorTeacherId,
      session: QuranSession(
        id: s.id,
        groupId: s.groupId,
        teacherId: s.teacherId,
        title: s.title,
        sessionDate: s.sessionDate,
        startTime: s.startTime,
        endTime: s.endTime,
        durationMinutes: s.durationMinutes,
        timezone: s.timezone,
        isExceptional: s.isExceptional,
        isRescheduled: s.isRescheduled,
        status: AppConstants.sessionCompleted,
        meetingLink: s.meetingLink,
        notes: s.notes,
        createdBy: s.createdBy,
        createdAt: s.createdAt,
        updatedAt: s.updatedAt,
      ),
    );
    state.notifyDataChanged();
    await _load();
    if (mounted) showAppSnack(context, 'تم حفظ الحصة وإنهاؤها بنجاح');
  }

  Future<void> _openQuickRecitationSheet(Student student) async {
    int surahNum = student.lastSurahNumber ?? 78; // النبأ default
    int ayahFrom = 1;
    int ayahTo = QuranData.getSurah(surahNum).ayahCount.clamp(1, 10);
    double score = 9;
    int mistakes = 0;
    String mastery = AppConstants.masteryMastered;
    final notesCtrl = TextEditingController();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final surah = QuranData.getSurah(surahNum);
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 18,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('تسجيل حفظ جديد - ${student.fullName}',
                      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: surahNum,
                    decoration: const InputDecoration(labelText: 'السورة'),
                    items: QuranData.surahs
                        .map((s) => DropdownMenuItem(
                              value: s.number,
                              child: Text('${s.number}. ${s.name} (${s.ayahCount} آية)'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setModal(() {
                          surahNum = v;
                          ayahFrom = 1;
                          ayahTo = QuranData.getSurah(v).ayahCount.clamp(1, 10);
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: '$ayahFrom',
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'من آية'),
                          onChanged: (v) => ayahFrom = int.tryParse(v) ?? 1,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          initialValue: '$ayahTo',
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: 'إلى آية (${surah.ayahCount})'),
                          onChanged: (v) => ayahTo = int.tryParse(v) ?? surah.ayahCount,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: score.toStringAsFixed(0),
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'الدرجة (من 10)'),
                          onChanged: (v) => score = double.tryParse(v) ?? 9,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          initialValue: '$mistakes',
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'عدد الأخطاء'),
                          onChanged: (v) => mistakes = int.tryParse(v) ?? 0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: mastery,
                    decoration: const InputDecoration(labelText: 'مستوى الإتقان'),
                    items: const [
                      DropdownMenuItem(value: 'mastered', child: Text('حفظ متقن (أخضر)')),
                      DropdownMenuItem(value: 'needs_consolidation', child: Text('يحتاج إلى تثبيت (أصفر)')),
                      DropdownMenuItem(value: 'in_progress', child: Text('حفظ جارٍ (أزرق)')),
                      DropdownMenuItem(value: 'needs_review', child: Text('يحتاج مراجعة مكثفة (أحمر)')),
                    ],
                    onChanged: (v) {
                      if (v != null) setModal(() => mastery = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(labelText: 'ملاحظات المحفظ'),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () async {
                      final state = context.read<AppState>();
                      await state.repo.addMemorizationRecord(
                        actor: state.currentUser!,
                        actorTeacherId: state.actorTeacherId,
                        studentId: student.id,
                        groupId: _group!.id,
                        sessionId: _session!.id,
                        surahNumber: surahNum,
                        ayahFrom: ayahFrom,
                        ayahTo: ayahTo,
                        recordDate: _session!.sessionDate,
                        score: score,
                        mistakesCount: mistakes,
                        masteryLevel: mastery,
                        notes: notesCtrl.text,
                      );
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    },
                    child: const Text('حفظ التسميع وتحديث خريطة القرآن'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (saved == true && mounted) {
      context.read<AppState>().notifyDataChanged();
      await _load();
      if (mounted) showAppSnack(context, 'تم تسجيل الحفظ وتحديث خريطة الإنجاز');
    }
  }

  Future<void> _openGroupAssignmentSheet() async {
    final titleCtrl = TextEditingController();
    final detailsCtrl = TextEditingController();
    String type = AppConstants.assignNewMem;
    DateTime due = DateTime.now().add(const Duration(days: 2));

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 18,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('إضافة واجب للحلقة (${_group!.name})',
                    style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'عنوان الواجب *'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'نوع الواجب'),
                  items: const [
                    DropdownMenuItem(value: 'new_memorization', child: Text('حفظ جديد')),
                    DropdownMenuItem(value: 'revision', child: Text('مراجعة')),
                    DropdownMenuItem(value: 'tajweed_rule', child: Text('تطبيق حكم تجويد')),
                    DropdownMenuItem(value: 'listen_recitation', child: Text('الاستماع لتلاوة')),
                    DropdownMenuItem(value: 'articulation_practice', child: Text('تدريب على مخارج الحروف')),
                  ],
                  onChanged: (v) {
                    if (v != null) setModal(() => type = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: detailsCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'تفاصيل الواجب'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: due,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 90)),
                    );
                    if (picked != null) setModal(() => due = picked);
                  },
                  icon: const Icon(Icons.event),
                  label: Text('موعد التسليم: ${AppDateUtils.isoDate(due)}'),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty) return;
                    final state = context.read<AppState>();
                    await state.repo.createAssignment(
                      actor: state.currentUser!,
                      actorTeacherId: state.actorTeacherId,
                      title: titleCtrl.text,
                      details: detailsCtrl.text,
                      assignmentType: type,
                      scope: 'group',
                      groupId: _group!.id,
                      teacherId: _group!.teacherId,
                      dueDate: AppDateUtils.isoDate(due),
                    );
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  },
                  child: const Text('إرسال الواجب للحلقة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (saved == true && mounted) {
      context.read<AppState>().notifyDataChanged();
      showAppSnack(context, 'تم إضافة الواجب للحلقة');
    }
  }

  Future<void> _openReassignTeacher() async {
    final state = context.read<AppState>();
    final teachers = await state.repo.getTeachers(actor: state.currentUser!);
    String selected = _group!.teacherId;
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تغيير المحفظ المسؤول'),
        content: DropdownButtonFormField<String>(
          initialValue: selected,
          items: teachers.map((t) => DropdownMenuItem(value: t.id, child: Text(t.fullName))).toList(),
          onChanged: (v) {
            if (v != null) selected = v;
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تحديث')),
        ],
      ),
    );
    if (ok == true && selected != _group!.teacherId && mounted) {
      await state.repo.reassignGroupTeacher(
        actor: state.currentUser!,
        groupId: _group!.id,
        newTeacherId: selected,
      );
      state.notifyDataChanged();
      await _load();
      if (mounted) showAppSnack(context, 'تم تغيير المحفظ مع الاحتفاظ بكامل السجل التاريخي');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AppState>().currentUser?.isAdmin ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(_group?.name ?? 'تفاصيل الحلقة'),
        actions: [
          if (_group?.meetingLink?.isNotEmpty ?? false)
            IconButton(
              tooltip: 'فتح رابط الاجتماع',
              icon: const Icon(Icons.videocam_rounded),
              onPressed: () async {
                final uri = Uri.tryParse(_group!.meetingLink!);
                if (uri != null) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
            ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'assign') _openGroupAssignmentSheet();
              if (v == 'teacher') _openReassignTeacher();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'assign', child: Text('إضافة واجب للحلقة')),
              if (isAdmin)
                const PopupMenuItem(value: 'teacher', child: Text('تغيير المحفظ المسؤول')),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _group == null || _session == null
              ? const Center(child: Text('تعذّر تحميل بيانات الحلقة'))
              : Column(
                  children: [
                    // Active session header
                    Container(
                      width: double.infinity,
                      color: AppTheme.primaryGreen.withValues(alpha: 0.08),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'حصة ${AppDateUtils.formatArabicDate(_session!.sessionDate)}',
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                ),
                                Text(
                                  '${AppDateUtils.formatTimeArabic(_session!.startTime)} - ${AppDateUtils.formatTimeArabic(_session!.endTime)} • ${AppConstants.sessionStatusLabel(_session!.status)}',
                                  style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          if (_session!.status != AppConstants.sessionCompleted)
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 40),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              onPressed: _finishSession,
                              icon: const Icon(Icons.check_circle_outline, size: 18),
                              label: const Text('إنهاء الحصة'),
                            )
                          else
                            const StatusBadge(label: 'منتهية', color: AppTheme.success),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _students.isEmpty
                          ? const EmptyStateWidget(
                              icon: Icons.school_outlined,
                              title: 'لا يوجد طلاب في هذه الحلقة',
                              subtitle: 'أضف طلابًا من تبويب الطلاب وأسندهم إلى هذه الحلقة.',
                            )
                          : ListView(
                              padding: const EdgeInsets.all(14),
                              children: [
                                const Text(
                                  'تسجيل الحضور بضغطة واحدة (اضغط على اسم الطالب لتسجيل المراجعة والتقييم والواجب):',
                                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                ),
                                const SizedBox(height: 8),
                                ..._students.map((st) {
                                  final att = _attendance[st.id]?.status;
                                  return Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: InkWell(
                                                  onTap: () => Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (_) => StudentDetailScreen(
                                                        studentId: st.id,
                                                        activeSessionId: _session!.id,
                                                      ),
                                                    ),
                                                  ).then((_) => _load()),
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        st.fullName,
                                                        style: const TextStyle(
                                                          fontSize: 15.5,
                                                          fontWeight: FontWeight.w700,
                                                        ),
                                                      ),
                                                      Text(
                                                        'آخر حفظ: ${QuranData.getSurahName(st.lastSurahNumber)} ${st.lastAyahNumber != null ? "(آية ${st.lastAyahNumber})" : ""}',
                                                        style: const TextStyle(
                                                          fontSize: 12,
                                                          color: AppTheme.textSecondary,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: 'تسجيل حفظ جديد سريع',
                                                icon: const Icon(Icons.menu_book_rounded, color: AppTheme.primaryGreen),
                                                onPressed: () => _openQuickRecitationSheet(st),
                                              ),
                                              IconButton(
                                                tooltip: 'ملف الطالب الكامل',
                                                icon: const Icon(Icons.open_in_new_rounded, size: 20),
                                                onPressed: () => Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (_) => StudentDetailScreen(
                                                      studentId: st.id,
                                                      activeSessionId: _session!.id,
                                                    ),
                                                  ),
                                                ).then((_) => _load()),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            children: [
                                              _AttChip(
                                                label: 'حاضر',
                                                selected: att == AppConstants.attPresent,
                                                color: AppTheme.success,
                                                onTap: () => _setAttendance(st, AppConstants.attPresent),
                                              ),
                                              _AttChip(
                                                label: 'متأخر',
                                                selected: att == AppConstants.attLate,
                                                color: AppTheme.warning,
                                                onTap: () => _setAttendance(st, AppConstants.attLate),
                                              ),
                                              _AttChip(
                                                label: 'غائب بعذر',
                                                selected: att == AppConstants.attAbsentExcused,
                                                color: AppTheme.info,
                                                onTap: () => _setAttendance(st, AppConstants.attAbsentExcused),
                                              ),
                                              _AttChip(
                                                label: 'بدون عذر',
                                                selected: att == AppConstants.attAbsentUnexcused,
                                                color: AppTheme.danger,
                                                onTap: () => _setAttendance(st, AppConstants.attAbsentUnexcused),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                                if (_pastSessions.isNotEmpty) ...[
                                  const SectionHeader(title: 'سجل الحصص السابقة'),
                                  ..._pastSessions.map((ps) => Card(
                                        child: ListTile(
                                          dense: true,
                                          leading: const Icon(Icons.history, size: 20),
                                          title: Text(AppDateUtils.formatArabicDate(ps.sessionDate)),
                                          subtitle: Text(
                                            '${AppDateUtils.formatTimeArabic(ps.startTime)} - ${AppDateUtils.formatTimeArabic(ps.endTime)}',
                                          ),
                                          trailing: StatusBadge(
                                            label: AppConstants.sessionStatusLabel(ps.status),
                                            color: ps.status == 'completed'
                                                ? AppTheme.success
                                                : AppTheme.textSecondary,
                                          ),
                                        ),
                                      )),
                                ],
                              ],
                            ),
                    ),
                  ],
                ),
    );
  }
}

class _AttChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _AttChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color : color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: selected ? 1 : 0.35)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : color,
          ),
        ),
      ),
    );
  }
}
