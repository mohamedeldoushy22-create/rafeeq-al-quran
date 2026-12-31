import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/data/quran_data.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../services/quran_progress_service.dart';
import '../../services/report_service.dart';
import '../../widgets/common_widgets.dart';
import '../quran_map/quran_map_screen.dart';
import '../whatsapp/whatsapp_screen.dart';

class StudentDetailScreen extends StatefulWidget {
  final String studentId;
  final String? activeSessionId;

  const StudentDetailScreen({
    super.key,
    required this.studentId,
    this.activeSessionId,
  });

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  Student? _student;
  String _teacherName = '-';
  String _groupName = '-';
  List<MemorizationRecord> _memRecords = [];
  List<RevisionRecord> _revRecords = [];
  List<TajweedAssessment> _assessments = [];
  List<Assignment> _assignments = [];
  List<AttendanceRecord> _attendance = [];
  List<MonthlyReport> _monthlyReports = [];
  List<GroupStudentHistory> _history = [];
  Map<String, String> _allTeacherNames = {};
  Map<String, String> _allGroupNames = {};
  QuranAchievementSummary? _progress;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final user = state.currentUser!;
    setState(() => _loading = true);
    try {
      final s = await state.repo.getStudentById(
        actor: user,
        actorTeacherId: state.actorTeacherId,
        studentId: widget.studentId,
      );
      if (s == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      final t = s.currentTeacherId != null ? await state.repo.getTeacherById(s.currentTeacherId!) : null;
      final g = s.currentGroupId != null ? await state.repo.getGroupById(s.currentGroupId!) : null;
      final mem = await state.repo.getStudentMemorizationRecords(
        actor: user,
        actorTeacherId: state.actorTeacherId,
        studentId: s.id,
      );
      final rev = await state.repo.getStudentRevisionRecords(
        actor: user,
        actorTeacherId: state.actorTeacherId,
        studentId: s.id,
      );
      final evals = await state.repo.getStudentAssessments(
        actor: user,
        actorTeacherId: state.actorTeacherId,
        studentId: s.id,
      );
      final assigns = await state.repo.getAssignments(
        actor: user,
        actorTeacherId: state.actorTeacherId,
        studentId: s.id,
        groupId: s.currentGroupId,
      );
      final att = await state.repo.getStudentAttendance(
        actor: user,
        actorTeacherId: state.actorTeacherId,
        studentId: s.id,
      );
      final reports = await state.repo.getStudentMonthlyReports(s.id);
      final history = await state.repo.getStudentTransferHistory(
        actor: user,
        actorTeacherId: state.actorTeacherId,
        studentId: s.id,
      );
      final allTeachers = await state.repo.getTeachers(actor: user, actorTeacherId: state.actorTeacherId);
      final allGroups = await state.repo.getGroups(actor: user, actorTeacherId: state.actorTeacherId);
      final prog = QuranProgressService.compute(memRecords: mem, revRecords: rev);

      if (mounted) {
        setState(() {
          _student = s;
          _teacherName = t?.fullName ?? '-';
          _groupName = g?.name ?? 'بدون حلقة';
          _memRecords = mem;
          _revRecords = rev;
          _assessments = evals;
          _assignments = assigns;
          _attendance = att;
          _monthlyReports = reports;
          _history = history;
          _allTeacherNames = {for (final x in allTeachers) x.id: x.fullName};
          _allGroupNames = {for (final x in allGroups) x.id: x.name};
          _progress = prog;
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

  Future<void> _addMemorization() async {
    final s = _student!;
    int surahNum = s.lastSurahNumber ?? 78;
    int ayahFrom = 1;
    int ayahTo = QuranData.getSurah(surahNum).ayahCount.clamp(1, 10);
    double score = 9;
    int mistakes = 0;
    String mastery = AppConstants.masteryMastered;
    final notesCtrl = TextEditingController();

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 18,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('تسجيل حفظ جديد', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: surahNum,
                  decoration: const InputDecoration(labelText: 'السورة'),
                  items: QuranData.surahs
                      .map((sr) => DropdownMenuItem(
                            value: sr.number,
                            child: Text('${sr.number}. ${sr.name} (${sr.ayahCount} آية)'),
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
                Row(children: [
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
                      decoration: InputDecoration(
                          labelText: 'إلى آية (${QuranData.getSurah(surahNum).ayahCount})'),
                      onChanged: (v) => ayahTo = int.tryParse(v) ?? 1,
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: '9',
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'النتيجة (من 10)'),
                      onChanged: (v) => score = double.tryParse(v) ?? 9,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      initialValue: '0',
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'الأخطاء'),
                      onChanged: (v) => mistakes = int.tryParse(v) ?? 0,
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: mastery,
                  decoration: const InputDecoration(labelText: 'مستوى الإتقان'),
                  items: const [
                    DropdownMenuItem(value: 'mastered', child: Text('حفظ متقن (أخضر)')),
                    DropdownMenuItem(value: 'needs_consolidation', child: Text('يحتاج تثبيت (أصفر)')),
                    DropdownMenuItem(value: 'in_progress', child: Text('حفظ جارٍ (أزرق)')),
                    DropdownMenuItem(value: 'needs_review', child: Text('مراجعة مكثفة (أحمر)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setModal(() => mastery = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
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
                      studentId: s.id,
                      groupId: s.currentGroupId ?? '',
                      sessionId: widget.activeSessionId,
                      surahNumber: surahNum,
                      ayahFrom: ayahFrom,
                      ayahTo: ayahTo,
                      score: score,
                      mistakesCount: mistakes,
                      masteryLevel: mastery,
                      notes: notesCtrl.text,
                    );
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  },
                  child: const Text('حفظ وتحديث خريطة القرآن'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true && mounted) {
      context.read<AppState>().notifyDataChanged();
      await _load();
      if (mounted) showAppSnack(context, 'تم تسجيل الحفظ وتحديث خريطة القرآن');
    }
  }

  Future<void> _addRevision() async {
    final s = _student!;
    int surahNum = s.lastSurahNumber ?? 78;
    int ayahFrom = 1;
    int ayahTo = QuranData.getSurah(surahNum).ayahCount;
    double score = 8.5;
    bool intensive = false;
    final weakCtrl = TextEditingController();
    final repeatCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 18,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('تسجيل مراجعة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: surahNum,
                  decoration: const InputDecoration(labelText: 'السورة'),
                  items: QuranData.surahs
                      .map((sr) => DropdownMenuItem(value: sr.number, child: Text('${sr.number}. ${sr.name}')))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setModal(() {
                        surahNum = v;
                        ayahFrom = 1;
                        ayahTo = QuranData.getSurah(v).ayahCount;
                      });
                    }
                  },
                ),
                const SizedBox(height: 10),
                Row(children: [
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
                      decoration: const InputDecoration(labelText: 'إلى آية'),
                      onChanged: (v) => ayahTo = int.tryParse(v) ?? ayahTo,
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                TextFormField(
                  initialValue: '8.5',
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'نتيجة المراجعة (من 10)'),
                  onChanged: (v) => score = double.tryParse(v) ?? 8.5,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: weakCtrl,
                  decoration: const InputDecoration(labelText: 'مواضع الضعف'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: repeatCtrl,
                  decoration: const InputDecoration(labelText: 'الأجزاء التي تحتاج إلى إعادة'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تمييز باللون الأحمر (تحتاج مراجعة مكثفة)'),
                  value: intensive,
                  onChanged: (v) => setModal(() => intensive = v),
                ),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'ملاحظات'),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    final state = context.read<AppState>();
                    await state.repo.addRevisionRecord(
                      actor: state.currentUser!,
                      actorTeacherId: state.actorTeacherId,
                      studentId: s.id,
                      groupId: s.currentGroupId ?? '',
                      sessionId: widget.activeSessionId,
                      surahNumber: surahNum,
                      ayahFrom: ayahFrom,
                      ayahTo: ayahTo,
                      score: score,
                      weakPoints: weakCtrl.text,
                      partsToRepeat: repeatCtrl.text,
                      needsIntensiveReview: intensive,
                      notes: notesCtrl.text,
                    );
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  },
                  child: const Text('حفظ المراجعة وتحديث الخريطة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true && mounted) {
      context.read<AppState>().notifyDataChanged();
      await _load();
      if (mounted) showAppSnack(context, 'تم تسجيل المراجعة بنجاح');
    }
  }

  Future<void> _addAssessment() async {
    int qMem = 4, qRev = 4, qTaj = 4, qArt = 4, qFoc = 4, qCom = 5, qInt = 4;
    final notesCtrl = TextEditingController();

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 18,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('إضافة تقييم شامل (1 إلى 5)',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                StarRatingPicker(label: 'جودة الحفظ', value: qMem, onChanged: (v) => setModal(() => qMem = v)),
                StarRatingPicker(label: 'إتقان المراجعة', value: qRev, onChanged: (v) => setModal(() => qRev = v)),
                StarRatingPicker(label: 'أحكام التجويد', value: qTaj, onChanged: (v) => setModal(() => qTaj = v)),
                StarRatingPicker(label: 'مخارج الحروف', value: qArt, onChanged: (v) => setModal(() => qArt = v)),
                StarRatingPicker(label: 'التركيز', value: qFoc, onChanged: (v) => setModal(() => qFoc = v)),
                StarRatingPicker(label: 'الالتزام', value: qCom, onChanged: (v) => setModal(() => qCom = v)),
                StarRatingPicker(label: 'التفاعل', value: qInt, onChanged: (v) => setModal(() => qInt = v)),
                const SizedBox(height: 8),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'ملاحظات التقييم'),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    final state = context.read<AppState>();
                    await state.repo.addAssessment(
                      actor: state.currentUser!,
                      actorTeacherId: state.actorTeacherId,
                      studentId: _student!.id,
                      groupId: _student!.currentGroupId ?? '',
                      sessionId: widget.activeSessionId,
                      memorizationQuality: qMem,
                      revisionMastery: qRev,
                      tajweedRules: qTaj,
                      articulationPoints: qArt,
                      focus: qFoc,
                      commitment: qCom,
                      interaction: qInt,
                      notes: notesCtrl.text,
                    );
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  },
                  child: const Text('حفظ التقييم'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true && mounted) {
      context.read<AppState>().notifyDataChanged();
      await _load();
      if (mounted) showAppSnack(context, 'تم تسجيل التقييم بنجاح');
    }
  }

  Future<void> _addAssignment() async {
    final titleCtrl = TextEditingController();
    final detailsCtrl = TextEditingController();
    String type = AppConstants.assignNewMem;
    DateTime due = DateTime.now().add(const Duration(days: 2));

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 18,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('إضافة واجب للطالب', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'اسم الواجب *')),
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
                TextField(controller: detailsCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'التفاصيل')),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final p = await showDatePicker(
                      context: ctx,
                      initialDate: due,
                      firstDate: DateTime.now().subtract(const Duration(days: 1)),
                      lastDate: DateTime.now().add(const Duration(days: 90)),
                    );
                    if (p != null) setModal(() => due = p);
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
                      scope: 'student',
                      studentId: _student!.id,
                      groupId: _student!.currentGroupId,
                      teacherId: _student!.currentTeacherId ?? state.actorTeacherId ?? '',
                      dueDate: AppDateUtils.isoDate(due),
                    );
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  },
                  child: const Text('حفظ الواجب'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true && mounted) {
      context.read<AppState>().notifyDataChanged();
      await _load();
      if (mounted) showAppSnack(context, 'تم إضافة الواجب بنجاح');
    }
  }

  Future<void> _generateMonthlyReport() async {
    final now = AppDateUtils.nowCairo();
    final state = context.read<AppState>();
    final recCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('إصدار التقرير الشهري (${AppConstants.monthName(now.month)} ${now.year})'),
        content: TextField(
          controller: recCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'توصية المحفظ للشهر القادم (اختياري)',
            hintText: 'يتم توليد التوصيات تلقائيًا عند ترك الحقل فارغًا',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إنشاء التقرير')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await state.repo.generateAndSaveMonthlyReport(
      actor: state.currentUser!,
      actorTeacherId: state.actorTeacherId,
      studentId: _student!.id,
      year: now.year,
      month: now.month,
      customRecommendations: recCtrl.text.isEmpty ? null : recCtrl.text,
    );
    await _load();
    if (mounted) showAppSnack(context, 'تم إنشاء التقرير الشهري بنجاح');
  }

  Future<void> _transferStudent() async {
    final state = context.read<AppState>();
    final groups = await state.repo.getGroups(actor: state.currentUser!);
    if (groups.isEmpty) return;
    String targetGroupId = groups.first.id;
    final reasonCtrl = TextEditingController();

    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نقل الطالب إلى حلقة/محفظ آخر'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'سيتم الاحتفاظ بكامل سجل الحفظ والمراجعة والحضور والتقييمات السابقة دون أي حذف.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: targetGroupId,
              decoration: const InputDecoration(labelText: 'الحلقة الجديدة'),
              items: groups.map((g) => DropdownMenuItem(value: g.id, child: Text(g.name))).toList(),
              onChanged: (v) {
                if (v != null) targetGroupId = v;
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'سبب النقل (اختياري)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تنفيذ النقل')),
        ],
      ),
    );
    if (ok == true && mounted) {
      final targetGroup = groups.firstWhere((g) => g.id == targetGroupId);
      await state.repo.transferStudent(
        actor: state.currentUser!,
        studentId: _student!.id,
        newGroupId: targetGroup.id,
        newTeacherId: targetGroup.teacherId,
        reason: reasonCtrl.text,
      );
      state.notifyDataChanged();
      await _load();
      if (mounted) showAppSnack(context, 'تم نقل الطالب مع الاحتفاظ الكامل بسجله التاريخي');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().currentUser!;
    final isReadOnly = user.isParent;

    return Scaffold(
      appBar: AppBar(
        title: Text(_student?.fullName ?? 'ملف الطالب'),
        actions: [
          if (_student != null)
            IconButton(
              tooltip: 'خريطة إنجاز القرآن',
              icon: const Icon(Icons.grid_view_rounded),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => QuranMapScreen(student: _student!),
                ),
              ),
            ),
          if (_student != null && !isReadOnly)
            IconButton(
              tooltip: 'رسالة واتساب جاهزة',
              icon: const Icon(Icons.chat_rounded),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => WhatsAppScreen(preselectedStudent: _student),
                ),
              ),
            ),
          if (user.isAdmin && _student != null)
            IconButton(
              tooltip: 'نقل الطالب لحلقة/محفظ آخر',
              icon: const Icon(Icons.swap_horiz_rounded),
              onPressed: _transferStudent,
            ),
        ],
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          indicatorColor: AppTheme.accentGold,
          labelColor: Colors.white,
          unselectedLabelColor: const Color(0xFFD5E2DC),
          tabs: const [
            Tab(text: 'نظرة عامة'),
            Tab(text: 'الحفظ والمراجعة'),
            Tab(text: 'التقييمات'),
            Tab(text: 'الواجبات'),
            Tab(text: 'الحضور والتقارير'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _student == null
              ? const Center(child: Text('الطالب غير موجود'))
              : TabBarView(
                  controller: _tabs,
                  children: [
                    _buildOverviewTab(isReadOnly),
                    _buildMemRevTab(isReadOnly),
                    _buildAssessmentsTab(isReadOnly),
                    _buildAssignmentsTab(isReadOnly),
                    _buildAttendanceReportsTab(isReadOnly),
                  ],
                ),
    );
  }

  Widget _buildOverviewTab(bool isReadOnly) {
    final s = _student!;
    final p = _progress!;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Quran Map quick hero card
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => QuranMapScreen(student: s)),
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryGreen, AppTheme.primaryGreenLight],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'خريطة إنجاز الطالب في القرآن الكريم',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const Icon(Icons.arrow_back_ios_new, color: AppTheme.accentGold, size: 16),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: p.overallCompletionPercent / 100.0,
                  backgroundColor: Colors.white24,
                  color: AppTheme.accentGold,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(6),
                ),
                const SizedBox(height: 10),
                Text(
                  '${p.totalMemorizedAyahs} آية من ${QuranData.totalAyahs} (${p.overallCompletionPercent.toStringAsFixed(1)}%) • ${p.completedSurahsCount} سورة مكتملة • ${p.completedJuzCount} جزء',
                  style: const TextStyle(color: Color(0xFFEAE5D6), fontSize: 12.5),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('البيانات الأساسية', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const Divider(),
                _kv('الفئة / العمر', '${AppConstants.studentTypeLabel(s.studentType)} • ${s.age} سنة'),
                _kv('الحلقة الحالية', _groupName),
                _kv('المحفظ المسؤول', _teacherName),
                _kv('تاريخ الانضمام', AppDateUtils.formatArabicDate(s.joinDate)),
                _kv('مستوى الحفظ', s.memorizationLevel),
                _kv('مستوى التجويد', s.tajweedLevel),
                _kv('آخر سورة / آية', '${QuranData.getSurahName(s.lastSurahNumber)} ${s.lastAyahNumber != null ? "(آية ${s.lastAyahNumber})" : ""}'),
                _kv('هاتف الطالب', s.phone.isEmpty ? '-' : s.phone),
                if (s.parentName?.isNotEmpty ?? false)
                  _kv('ولي الأمر', '${s.parentName} (${s.parentPhone ?? "-"})'),
                if (s.notes?.isNotEmpty ?? false) _kv('ملاحظات', s.notes!),
              ],
            ),
          ),
        ),
        if (_history.isNotEmpty) ...[
          const SectionHeader(title: 'السجل التاريخي للحلقات والمحفظين'),
          ..._history.map((h) => Card(
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    h.status == 'active' ? Icons.check_circle : Icons.history,
                    color: h.status == 'active' ? AppTheme.success : AppTheme.textSecondary,
                  ),
                  title: Text(_allGroupNames[h.groupId] ?? 'حلقة سابقة'),
                  subtitle: Text(
                    'المحفظ: ${_allTeacherNames[h.teacherId] ?? "-"} • من ${AppDateUtils.formatArabicDate(h.joinedAt)}${h.leftAt != null ? " إلى ${AppDateUtils.formatArabicDate(h.leftAt)}" : " (حاليًا)"}',
                  ),
                ),
              )),
        ],
      ],
    );
  }

  Widget _buildMemRevTab(bool isReadOnly) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (!isReadOnly)
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _addMemorization,
                  icon: const Icon(Icons.add),
                  label: const Text('تسجيل حفظ جديد'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _addRevision,
                  icon: const Icon(Icons.repeat_rounded),
                  label: const Text('تسجيل مراجعة'),
                ),
              ),
            ],
          ),
        const SectionHeader(title: 'سجل الحفظ الجديد'),
        if (_memRecords.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('لا توجد سجلات حفظ بعد.', textAlign: TextAlign.center),
            ),
          )
        else
          ..._memRecords.map((m) => Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.masteryColor(m.masteryLevel).withValues(alpha: 0.15),
                    child: Text('${m.surahNumber}',
                        style: TextStyle(
                            color: AppTheme.masteryColor(m.masteryLevel),
                            fontWeight: FontWeight.w700,
                            fontSize: 12)),
                  ),
                  title: Text('سورة ${QuranData.getSurahName(m.surahNumber)} (${m.ayahFrom}-${m.ayahTo}) • ${m.ayahCount} آية'),
                  subtitle: Text(
                    '${AppDateUtils.formatArabicDate(m.recordDate)} • الدرجة ${m.score}/10 • أخطاء: ${m.mistakesCount}${m.notes?.isNotEmpty == true ? "\n${m.notes}" : ""}',
                  ),
                  trailing: StatusBadge(
                    label: AppConstants.masteryLabel(m.masteryLevel),
                    color: AppTheme.masteryColor(m.masteryLevel),
                  ),
                ),
              )),
        const SectionHeader(title: 'سجل المراجعة'),
        if (_revRecords.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('لا توجد سجلات مراجعة بعد.', textAlign: TextAlign.center),
            ),
          )
        else
          ..._revRecords.map((r) => Card(
                child: ListTile(
                  leading: Icon(
                    Icons.repeat_rounded,
                    color: r.needsIntensiveReview ? AppTheme.danger : AppTheme.info,
                  ),
                  title: Text('سورة ${QuranData.getSurahName(r.surahNumber)} (${r.ayahFrom}-${r.ayahTo})'),
                  subtitle: Text(
                    '${AppDateUtils.formatArabicDate(r.recordDate)} • الدرجة ${r.score}/10'
                    '${r.weakPoints?.isNotEmpty == true ? "\nمواضع ضعف: ${r.weakPoints}" : ""}'
                    '${r.partsToRepeat?.isNotEmpty == true ? "\nلإعادة: ${r.partsToRepeat}" : ""}',
                  ),
                  trailing: r.needsIntensiveReview
                      ? const StatusBadge(label: 'مراجعة مكثفة', color: AppTheme.danger)
                      : null,
                ),
              )),
      ],
    );
  }

  Widget _buildAssessmentsTab(bool isReadOnly) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (!isReadOnly)
          ElevatedButton.icon(
            onPressed: _addAssessment,
            icon: const Icon(Icons.star_outline_rounded),
            label: const Text('إضافة تقييم جديد (1 إلى 5)'),
          ),
        const SizedBox(height: 10),
        if (_assessments.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('لم يتم تسجيل تقييمات لهذا الطالب بعد.', textAlign: TextAlign.center),
            ),
          )
        else
          ..._assessments.map((a) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(AppDateUtils.formatArabicDate(a.assessmentDate),
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          StatusBadge(
                            label: 'المتوسط: ${a.averageScore.toStringAsFixed(1)} / 5',
                            color: a.averageScore >= 4
                                ? AppTheme.success
                                : (a.averageScore >= 3 ? AppTheme.warning : AppTheme.danger),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text('الحفظ: ${a.memorizationQuality}', style: const TextStyle(fontSize: 12)),
                          Text('المراجعة: ${a.revisionMastery}', style: const TextStyle(fontSize: 12)),
                          Text('التجويد: ${a.tajweedRules}', style: const TextStyle(fontSize: 12)),
                          Text('المخارج: ${a.articulationPoints}', style: const TextStyle(fontSize: 12)),
                          Text('التركيز: ${a.focus}', style: const TextStyle(fontSize: 12)),
                          Text('الالتزام: ${a.commitment}', style: const TextStyle(fontSize: 12)),
                          Text('التفاعل: ${a.interaction}', style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                      if (a.notes?.isNotEmpty ?? false) ...[
                        const SizedBox(height: 6),
                        Text('ملاحظات: ${a.notes}', style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
                      ],
                    ],
                  ),
                ),
              )),
      ],
    );
  }

  Widget _buildAssignmentsTab(bool isReadOnly) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (!isReadOnly)
          ElevatedButton.icon(
            onPressed: _addAssignment,
            icon: const Icon(Icons.assignment_add),
            label: const Text('إضافة واجب للطالب'),
          ),
        const SizedBox(height: 10),
        if (_assignments.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('لا توجد واجبات مسجلة.', textAlign: TextAlign.center),
            ),
          )
        else
          ..._assignments.map((a) {
            final color = a.status == 'completed'
                ? AppTheme.success
                : (a.status == 'late'
                    ? AppTheme.danger
                    : (a.status == 'in_progress' ? AppTheme.info : Colors.grey));
            return Card(
              child: ListTile(
                title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${AppConstants.assignmentTypeLabel(a.assignmentType)} • التسليم: ${AppDateUtils.formatArabicDate(a.dueDate)}'
                  '${a.details.isNotEmpty ? "\n${a.details}" : ""}',
                ),
                trailing: isReadOnly
                    ? StatusBadge(label: AppConstants.assignmentStatusLabel(a.status), color: color)
                    : PopupMenuButton<String>(
                        onSelected: (ns) async {
                          final state = context.read<AppState>();
                          await state.repo.updateAssignmentStatus(
                            actor: state.currentUser!,
                            actorTeacherId: state.actorTeacherId,
                            assignment: a,
                            newStatus: ns,
                          );
                          await _load();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'not_started', child: Text('لم يبدأ')),
                          PopupMenuItem(value: 'in_progress', child: Text('قيد التنفيذ')),
                          PopupMenuItem(value: 'completed', child: Text('مكتمل')),
                          PopupMenuItem(value: 'late', child: Text('متأخر')),
                        ],
                        child: StatusBadge(label: AppConstants.assignmentStatusLabel(a.status), color: color),
                      ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildAttendanceReportsTab(bool isReadOnly) {
    final total = _attendance.length;
    final attended = _attendance.where((a) => a.status == 'present' || a.status == 'late').length;
    final rate = total == 0 ? 0.0 : (attended / total) * 100.0;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.fact_check_outlined, color: AppTheme.primaryGreen),
            title: Text('نسبة الالتزام الإجمالية: ${rate.toStringAsFixed(1)}%'),
            subtitle: Text('إجمالي الجلسات المسجلة: $total'),
          ),
        ),
        if (!isReadOnly) ...[
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed: _generateMonthlyReport,
            icon: const Icon(Icons.picture_as_pdf_rounded),
            label: const Text('إصدار التقرير الشهري لهذا الطالب'),
          ),
        ],
        const SectionHeader(title: 'التقارير الشهرية'),
        if (_monthlyReports.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('لم يتم إصدار تقارير شهرية بعد.', textAlign: TextAlign.center),
            ),
          )
        else
          ..._monthlyReports.map((r) => Card(
                child: ListTile(
                  title: Text('تقرير ${AppConstants.monthName(r.reportMonth)} ${r.reportYear}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    'التزام: ${r.commitmentRate}% • حفظ: ${r.newMemAyahs} آية • مراجعة: ${r.revisionAyahs} آية • تقييم: ${r.avgEvaluation}/5',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'طباعة / معاينة PDF',
                        icon: const Icon(Icons.print_outlined, color: AppTheme.primaryGreen),
                        onPressed: () async {
                          final bytes = await ReportService.buildStudentMonthlyReportPdf(
                            report: r,
                            student: _student!,
                            teacherName: _teacherName,
                            groupName: _groupName,
                          );
                          await ReportService.previewAndPrintPdf(
                            bytes: bytes,
                            filename: 'report_${_student!.fullName}_${r.reportYear}_${r.reportMonth}.pdf',
                          );
                        },
                      ),
                      IconButton(
                        tooltip: 'مشاركة PDF عبر واتساب',
                        icon: const Icon(Icons.share_rounded, color: AppTheme.accentGold),
                        onPressed: () async {
                          final bytes = await ReportService.buildStudentMonthlyReportPdf(
                            report: r,
                            student: _student!,
                            teacherName: _teacherName,
                            groupName: _groupName,
                          );
                          await ReportService.sharePdfFile(
                            bytes: bytes,
                            filename: 'report_${r.reportYear}_${r.reportMonth}.pdf',
                            caption: 'التقرير الشهري للطالب ${_student!.fullName} - ${AppConstants.monthName(r.reportMonth)} ${r.reportYear}',
                          );
                        },
                      ),
                    ],
                  ),
                ),
              )),
        const SectionHeader(title: 'سجل الحضور والغياب'),
        ..._attendance.take(25).map((a) {
          final color = a.status == 'present'
              ? AppTheme.success
              : (a.status == 'late'
                  ? AppTheme.warning
                  : (a.status == 'absent_excused' ? AppTheme.info : AppTheme.danger));
          return Card(
            child: ListTile(
              dense: true,
              title: Text(AppDateUtils.formatArabicDate(a.attendanceDate)),
              subtitle: a.note?.isNotEmpty == true ? Text(a.note!) : null,
              trailing: StatusBadge(label: AppConstants.attendanceLabel(a.status), color: color),
            ),
          );
        }),
      ],
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 115,
              child: Text(k, style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
            ),
            Expanded(
              child: Text(v, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}
