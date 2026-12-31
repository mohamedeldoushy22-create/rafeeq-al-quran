import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/quran_data.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../services/whatsapp_service.dart';
import '../../widgets/common_widgets.dart';

class WhatsAppScreen extends StatefulWidget {
  final Student? preselectedStudent;
  const WhatsAppScreen({super.key, this.preselectedStudent});

  @override
  State<WhatsAppScreen> createState() => _WhatsAppScreenState();
}

class _WhatsAppScreenState extends State<WhatsAppScreen> {
  List<Student> _students = [];
  Student? _selectedStudent;
  WhatsAppTemplate _selectedTemplate = WhatsAppService.templates.first;
  final _phoneCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _selectedStudent = widget.preselectedStudent;
    _load();
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final students = await state.repo.getStudents(
      actor: state.currentUser!,
      actorTeacherId: state.actorTeacherId,
    );
    if (mounted) {
      setState(() {
        _students = students;
        if (_selectedStudent == null && students.isNotEmpty) {
          _selectedStudent = students.first;
        }
        _loading = false;
      });
      await _compose();
    }
  }

  Future<void> _compose() async {
    final state = context.read<AppState>();
    final s = _selectedStudent;
    if (s == null) {
      _messageCtrl.text = _selectedTemplate.body;
      return;
    }
    _phoneCtrl.text = s.preferredContactPhone;
    final teacher = s.currentTeacherId != null ? await state.repo.getTeacherById(s.currentTeacherId!) : null;
    final group = s.currentGroupId != null ? await state.repo.getGroupById(s.currentGroupId!) : null;
    final mem = await state.repo.getStudentMemorizationRecords(
      actor: state.currentUser!,
      actorTeacherId: state.actorTeacherId,
      studentId: s.id,
    );
    final rev = await state.repo.getStudentRevisionRecords(
      actor: state.currentUser!,
      actorTeacherId: state.actorTeacherId,
      studentId: s.id,
    );
    final evals = await state.repo.getStudentAssessments(
      actor: state.currentUser!,
      actorTeacherId: state.actorTeacherId,
      studentId: s.id,
    );
    final assigns = await state.repo.getAssignments(
      actor: state.currentUser!,
      actorTeacherId: state.actorTeacherId,
      studentId: s.id,
      groupId: s.currentGroupId,
    );
    final now = AppDateUtils.nowCairo();
    final attRate = await state.repo.getMonthlyAttendanceRate(s.id, now.year, now.month);

    final lastMem = mem.isNotEmpty
        ? 'سورة ${QuranData.getSurahName(mem.first.surahNumber)} (${mem.first.ayahFrom}-${mem.first.ayahTo})'
        : 'لم يُسجَّل بعد';
    final lastRev = rev.isNotEmpty
        ? 'سورة ${QuranData.getSurahName(rev.first.surahNumber)} (${rev.first.ayahFrom}-${rev.first.ayahTo})'
        : 'لم يُسجَّل بعد';
    final lastEval = evals.isNotEmpty ? '${evals.first.averageScore.toStringAsFixed(1)} / 5' : 'لم يُقيَّم بعد';
    final lastAssign = assigns.isNotEmpty ? assigns.first.title : 'لا يوجد واجب حالي';
    final scheduleText = group != null
        ? '${AppDateUtils.formatTimeArabic(group.startTime)} - ${AppDateUtils.formatTimeArabic(group.endTime)}'
        : 'غير محدد';

    final rendered = WhatsAppService.renderTemplate(_selectedTemplate.body, {
      'اسم الطالب': s.fullName,
      'اسم المحفظ': teacher?.fullName ?? state.currentUser!.fullName,
      'موعد الحلقة': scheduleText,
      'رابط الاجتماع': group?.meetingLink ?? 'سيتم الإرسال قبل الحلقة',
      'الحفظ الجديد': lastMem,
      'المراجعة': lastRev,
      'التقييم': lastEval,
      'الواجب': lastAssign,
      'نسبة الحضور': '${attRate.toStringAsFixed(0)}%',
      'ملاحظات': mem.isNotEmpty ? (mem.first.notes ?? 'ممتاز، استمر على هذا المستوى') : '',
    });

    if (mounted) setState(() => _messageCtrl.text = rendered);
  }

  Future<void> _sendOrShare({required bool directWhatsApp}) async {
    final msg = _messageCtrl.text.trim();
    if (msg.isEmpty) return;

    if (directWhatsApp) {
      await WhatsAppService.openWhatsAppChat(rawPhone: _phoneCtrl.text, message: msg);
    } else {
      await WhatsAppService.shareTextViaSheet(msg, subject: _selectedTemplate.title);
    }

    if (!mounted) return;
    // IMPORTANT: Never assume message was actually sent — ask user to confirm!
    final confirmed = await confirmDialog(
      context,
      title: 'تأكيد إرسال الرسالة',
      message: 'تم فتح تطبيق المشاركة/واتساب بنجاح.\nهل قمت بإرسال الرسالة بالفعل لتسجيلها في سجل التواصل؟',
      confirmLabel: 'نعم، تم الإرسال',
    );

    if (!mounted) return;
    final state = context.read<AppState>();
    await state.repo.logParentContact(
      actor: state.currentUser!,
      parentId: _selectedStudent?.parentId,
      studentId: _selectedStudent?.id,
      teacherId: state.actorTeacherId,
      channel: directWhatsApp ? 'whatsapp' : 'share_sheet',
      messageType: _selectedTemplate.key,
      messagePreview: msg.length > 200 ? '${msg.substring(0, 200)}...' : msg,
      confirmedStatus: confirmed ? 'confirmed_sent' : 'opened_share',
    );
    if (mounted) {
      showAppSnack(
        context,
        confirmed ? 'تم تأكيد وتسجيل الرسالة في سجل التواصل' : 'تم حفظ العملية كمسودة مشاركة غير مؤكدة',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('رسائل واتساب الجاهزة')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_students.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: _selectedStudent?.id,
                    decoration: const InputDecoration(labelText: 'اختر الطالب (لتعبئة المتغيرات تلقائيًا)'),
                    items: _students
                        .map((s) => DropdownMenuItem(value: s.id, child: Text(s.fullName)))
                        .toList(),
                    onChanged: (id) {
                      setState(() => _selectedStudent = _students.firstWhere((x) => x.id == id));
                      _compose();
                    },
                  ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedTemplate.key,
                  decoration: const InputDecoration(labelText: 'قالب الرسالة'),
                  items: WhatsAppService.templates
                      .map((t) => DropdownMenuItem(value: t.key, child: Text(t.title)))
                      .toList(),
                  onChanged: (k) {
                    setState(() =>
                        _selectedTemplate = WhatsAppService.templates.firstWhere((x) => x.key == k));
                    _compose();
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'رقم واتساب ولي الأمر / الطالب',
                    prefixIcon: Icon(Icons.phone_outlined),
                    hintText: 'مثال: 010xxxxxxxx',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _messageCtrl,
                  maxLines: 9,
                  decoration: const InputDecoration(
                    labelText: 'نص الرسالة (يمكنك التعديل قبل الإرسال)',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () => _sendOrShare(directWhatsApp: true),
                  icon: const Icon(Icons.chat_rounded),
                  label: const Text('فتح وإرسال عبر واتساب'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _sendOrShare(directWhatsApp: false),
                  icon: const Icon(Icons.share_rounded),
                  label: const Text('مشاركة عبر قائمة أندرويد الرسمية'),
                ),
                const SizedBox(height: 10),
                const Text(
                  'ملاحظة: يعتمد التطبيق على المشاركة الرسمية في أندرويد وروابط واتساب المجانية دون أي اشتراك API مدفوع، ولا يفترض إرسال الرسالة إلا بعد تأكيدك.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
              ],
            ),
    );
  }
}
