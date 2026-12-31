import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';

class TeachersScreen extends StatefulWidget {
  const TeachersScreen({super.key});

  @override
  State<TeachersScreen> createState() => _TeachersScreenState();
}

class _TeachersScreenState extends State<TeachersScreen> {
  List<Teacher> _teachers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final user = state.currentUser;
    if (user == null) return;
    setState(() => _loading = true);
    final list = await state.repo.getTeachers(actor: user, actorTeacherId: state.actorTeacherId);
    if (mounted) {
      setState(() {
        _teachers = list;
        _loading = false;
      });
    }
  }

  Future<void> _openTeacherForm({Teacher? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final specCtrl = TextEditingController(text: existing?.specialization ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    final usernameCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    bool canAddStudents = existing?.canAddStudents ?? true;
    final formKey = GlobalKey<FormState>();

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
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    existing == null ? 'إضافة محفظ جديد' : 'تعديل بيانات المحفظ',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'الاسم الكامل *'),
                    validator: (v) => (v == null || v.trim().length < 2) ? 'أدخل اسم المحفظ' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'رقم الهاتف *'),
                    validator: (v) => (v == null || v.trim().length < 8) ? 'أدخل رقم هاتف صحيح' : null,
                  ),
                  if (existing == null) ...[
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: usernameCtrl,
                      decoration: const InputDecoration(labelText: 'اسم المستخدم للدخول *'),
                      validator: (v) => (v == null || v.trim().length < 3) ? '3 أحرف على الأقل' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: passCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'كلمة المرور *'),
                      validator: (v) => (v == null || v.length < 6) ? '6 أحرف على الأقل' : null,
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(labelText: 'البريد الإلكتروني (اختياري)'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: specCtrl,
                    decoration: const InputDecoration(labelText: 'التخصص / الإجازات (اختياري)'),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('السماح للمحفظ بإضافة طلاب جدد'),
                    value: canAddStudents,
                    onChanged: (v) => setModal(() => canAddStudents = v),
                  ),
                  TextFormField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'ملاحظات'),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      final state = context.read<AppState>();
                      try {
                        if (existing == null) {
                          await state.repo.createTeacher(
                            actor: state.currentUser!,
                            fullName: nameCtrl.text,
                            username: usernameCtrl.text,
                            password: passCtrl.text,
                            phone: phoneCtrl.text,
                            email: emailCtrl.text.isEmpty ? null : emailCtrl.text,
                            specialization: specCtrl.text.isEmpty ? null : specCtrl.text,
                            canAddStudents: canAddStudents,
                            notes: notesCtrl.text.isEmpty ? null : notesCtrl.text,
                          );
                        } else {
                          await state.repo.updateTeacher(
                            actor: state.currentUser!,
                            teacher: Teacher(
                              id: existing.id,
                              userId: existing.userId,
                              fullName: nameCtrl.text,
                              phone: phoneCtrl.text,
                              email: emailCtrl.text.isEmpty ? null : emailCtrl.text,
                              specialization: specCtrl.text.isEmpty ? null : specCtrl.text,
                              canAddStudents: canAddStudents,
                              notes: notesCtrl.text.isEmpty ? null : notesCtrl.text,
                              isActive: existing.isActive,
                              createdBy: existing.createdBy,
                              createdAt: existing.createdAt,
                              updatedAt: existing.updatedAt,
                            ),
                          );
                        }
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        if (ctx.mounted) showAppSnack(ctx, 'تعذّر الحفظ: $e', isError: true);
                      }
                    },
                    child: Text(existing == null ? 'حفظ المحفظ' : 'تحديث البيانات'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      context.read<AppState>().notifyDataChanged();
      await _load();
      if (mounted) showAppSnack(context, 'تم حفظ بيانات المحفظ بنجاح');
    }
  }

  Future<void> _toggleActive(Teacher t) async {
    final next = !t.isActive;
    final ok = await confirmDialog(
      context,
      title: next ? 'تفعيل حساب المحفظ' : 'إيقاف حساب المحفظ',
      message: next
          ? 'هل تريد إعادة تفعيل حساب ${t.fullName}؟'
          : 'سيتم إيقاف دخول ${t.fullName} مؤقتًا دون حذف أي من بياناته أو سجلات طلابه.',
      confirmLabel: next ? 'تفعيل' : 'إيقاف',
      isDanger: !next,
    );
    if (!ok || !mounted) return;
    final state = context.read<AppState>();
    await state.repo.setTeacherActive(
      actor: state.currentUser!,
      teacherId: t.id,
      isActive: next,
    );
    state.notifyDataChanged();
    await _load();
  }

  Future<void> _resetPassword(Teacher t) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('إعادة تعيين كلمة مرور ${t.fullName}'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'كلمة المرور الجديدة (6 أحرف فأكثر)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok == true && ctrl.text.length >= 6 && mounted) {
      final state = context.read<AppState>();
      await state.repo.changePassword(
        actor: state.currentUser!,
        targetUserId: t.userId,
        newPassword: ctrl.text,
      );
      if (mounted) showAppSnack(context, 'تم تحديث كلمة المرور بنجاح');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AppState>().currentUser?.isAdmin ?? false;
    return Scaffold(
      appBar: AppBar(title: const Text('إدارة المحفظين')),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openTeacherForm(),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('إضافة محفظ'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _teachers.isEmpty
              ? EmptyStateWidget(
                  icon: Icons.supervisor_account_outlined,
                  title: 'لا يوجد محفظون حتى الآن',
                  subtitle: 'أضف أول محفظ لإنشاء الحلقات وإسناد الطلاب إليه.',
                  actionLabel: isAdmin ? 'إضافة محفظ' : null,
                  onAction: isAdmin ? () => _openTeacherForm() : null,
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: _teachers.length,
                  itemBuilder: (ctx, i) {
                    final t = _teachers[i];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: t.isActive
                              ? AppTheme.primaryGreen.withValues(alpha: 0.12)
                              : Colors.grey.shade200,
                          child: Icon(
                            Icons.person,
                            color: t.isActive ? AppTheme.primaryGreen : Colors.grey,
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(t.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                            ),
                            StatusBadge(
                              label: t.isActive ? 'نشط' : 'موقوف',
                              color: t.isActive ? AppTheme.success : AppTheme.danger,
                            ),
                          ],
                        ),
                        subtitle: Text('${t.phone}${t.specialization != null ? " • ${t.specialization}" : ""}'),
                        trailing: isAdmin
                            ? PopupMenuButton<String>(
                                onSelected: (v) {
                                  if (v == 'edit') _openTeacherForm(existing: t);
                                  if (v == 'toggle') _toggleActive(t);
                                  if (v == 'pass') _resetPassword(t);
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(value: 'edit', child: Text('تعديل البيانات')),
                                  const PopupMenuItem(value: 'pass', child: Text('تغيير كلمة المرور')),
                                  PopupMenuItem(
                                    value: 'toggle',
                                    child: Text(t.isActive ? 'إيقاف الحساب مؤقتًا' : 'تفعيل الحساب'),
                                  ),
                                ],
                              )
                            : null,
                      ),
                    );
                  },
                ),
    );
  }
}
