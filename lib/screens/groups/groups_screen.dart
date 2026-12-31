import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';
import 'group_detail_screen.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  List<QuranGroup> _groups = [];
  Map<String, String> _teacherNames = {};
  Map<String, int> _studentCounts = {};
  bool _loading = true;
  int _lastVersion = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final v = context.watch<AppState>().dataVersion;
    if (v != _lastVersion) {
      _lastVersion = v;
      _load();
    }
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final user = state.currentUser;
    if (user == null) return;
    setState(() => _loading = true);
    final groups = await state.repo.getGroups(actor: user, actorTeacherId: state.actorTeacherId);
    final teachers = await state.repo.getTeachers(actor: user, actorTeacherId: state.actorTeacherId);
    final students = await state.repo.getStudents(actor: user, actorTeacherId: state.actorTeacherId);

    final tMap = {for (final t in teachers) t.id: t.fullName};
    final cMap = <String, int>{};
    for (final s in students) {
      if (s.currentGroupId != null && s.isActive) {
        cMap[s.currentGroupId!] = (cMap[s.currentGroupId!] ?? 0) + 1;
      }
    }

    if (mounted) {
      setState(() {
        _groups = groups;
        _teacherNames = tMap;
        _studentCounts = cMap;
        _loading = false;
      });
    }
  }

  Future<void> _openGroupForm({QuranGroup? existing}) async {
    final state = context.read<AppState>();
    final teachers = await state.repo.getTeachers(
      actor: state.currentUser!,
      actorTeacherId: state.actorTeacherId,
    );
    if (teachers.isEmpty) {
      if (mounted) {
        showAppSnack(context, 'أضف محفظًا أولًا قبل إنشاء حلقة جديدة.', isError: true);
      }
      return;
    }

    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final codeCtrl = TextEditingController(
      text: existing?.code ?? 'G-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
    );
    final levelCtrl = TextEditingController(text: existing?.educationLevel ?? 'جزء عمّ');
    final linkCtrl = TextEditingController(text: existing?.meetingLink ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    final startCtrl = TextEditingController(text: existing?.startTime ?? '17:00');
    final endCtrl = TextEditingController(text: existing?.endTime ?? '18:00');

    String selectedTeacherId = existing?.teacherId ?? teachers.first.id;
    String groupType = existing?.groupType ?? AppConstants.typeChild;
    String status = existing?.status ?? AppConstants.groupActive;
    final selectedDays = <int>{...(existing?.daysOfWeek ?? [6, 1, 3])};
    final formKey = GlobalKey<FormState>();

    if (!mounted) return;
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
                    existing == null ? 'إنشاء حلقة جديدة' : 'تعديل بيانات الحلقة',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'اسم الحلقة *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'أدخل اسم الحلقة' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: codeCtrl,
                    decoration: const InputDecoration(labelText: 'كود الحلقة *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'أدخل كود الحلقة' : null,
                  ),
                  const SizedBox(height: 10),
                  if (state.currentUser!.isAdmin)
                    DropdownButtonFormField<String>(
                      initialValue: selectedTeacherId,
                      decoration: const InputDecoration(labelText: 'المحفظ المسؤول *'),
                      items: teachers
                          .map((t) => DropdownMenuItem(value: t.id, child: Text(t.fullName)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModal(() => selectedTeacherId = v);
                      },
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: groupType,
                          decoration: const InputDecoration(labelText: 'نوع الحلقة'),
                          items: const [
                            DropdownMenuItem(value: 'child', child: Text('أطفال')),
                            DropdownMenuItem(value: 'adult', child: Text('كبار')),
                          ],
                          onChanged: (v) {
                            if (v != null) setModal(() => groupType = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: status,
                          decoration: const InputDecoration(labelText: 'الحالة'),
                          items: const [
                            DropdownMenuItem(value: 'active', child: Text('نشطة')),
                            DropdownMenuItem(value: 'paused', child: Text('متوقفة مؤقتًا')),
                            DropdownMenuItem(value: 'archived', child: Text('مؤرشفة')),
                          ],
                          onChanged: (v) {
                            if (v != null) setModal(() => status = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: levelCtrl,
                    decoration: const InputDecoration(labelText: 'المستوى التعليمي'),
                  ),
                  const SizedBox(height: 10),
                  const Text('أيام الانعقاد:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: AppConstants.orderedWeekDays.map((d) {
                      final active = selectedDays.contains(d);
                      return FilterChip(
                        label: Text(AppConstants.dayName(d)),
                        selected: active,
                        selectedColor: AppTheme.primaryGreen,
                        labelStyle: TextStyle(
                          color: active ? Colors.white : AppTheme.textPrimary,
                          fontSize: 12,
                        ),
                        onSelected: (v) => setModal(() {
                          if (v) {
                            selectedDays.add(d);
                          } else {
                            selectedDays.remove(d);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: startCtrl,
                          readOnly: true,
                          decoration: const InputDecoration(labelText: 'وقت البداية'),
                          onTap: () async {
                            final parts = startCtrl.text.split(':');
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: TimeOfDay(
                                hour: int.tryParse(parts[0]) ?? 17,
                                minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
                              ),
                            );
                            if (picked != null) {
                              setModal(() => startCtrl.text =
                                  '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: endCtrl,
                          readOnly: true,
                          decoration: const InputDecoration(labelText: 'وقت النهاية'),
                          onTap: () async {
                            final parts = endCtrl.text.split(':');
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: TimeOfDay(
                                hour: int.tryParse(parts[0]) ?? 18,
                                minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
                              ),
                            );
                            if (picked != null) {
                              setModal(() => endCtrl.text =
                                  '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: linkCtrl,
                    decoration: const InputDecoration(
                      labelText: 'رابط Google Meet أو Zoom',
                      prefixIcon: Icon(Icons.videocam_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'ملاحظات'),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      if (selectedDays.isEmpty) {
                        showAppSnack(ctx, 'اختر يومًا واحدًا على الأقل للحلقة', isError: true);
                        return;
                      }
                      // Conflict detection warning
                      final conflicts = await state.repo.detectTeacherConflicts(
                        teacherId: selectedTeacherId,
                        daysOfWeek: selectedDays.toList(),
                        startTime: startCtrl.text,
                        endTime: endCtrl.text,
                        excludeGroupId: existing?.id,
                      );
                      if (conflicts.isNotEmpty && ctx.mounted) {
                        final first = conflicts.first;
                        final proceed = await confirmDialog(
                          ctx,
                          title: 'تنبيه تعارض مواعيد!',
                          message:
                              'يوجد تعارض مع حلقة "${first.conflictingGroupName}" يوم ${first.date} (${AppDateUtils.formatTimeArabic(first.startTime)} - ${AppDateUtils.formatTimeArabic(first.endTime)}). هل تريد المتابعة رغم التعارض؟',
                          confirmLabel: 'متابعة',
                          isDanger: true,
                        );
                        if (!proceed) return;
                      }
                      try {
                        if (existing == null) {
                          await state.repo.createGroup(
                            actor: state.currentUser!,
                            name: nameCtrl.text,
                            code: codeCtrl.text,
                            teacherId: selectedTeacherId,
                            groupType: groupType,
                            educationLevel: levelCtrl.text,
                            daysOfWeek: selectedDays.toList(),
                            startTime: startCtrl.text,
                            endTime: endCtrl.text,
                            meetingLink: linkCtrl.text.isEmpty ? null : linkCtrl.text,
                            notes: notesCtrl.text.isEmpty ? null : notesCtrl.text,
                          );
                        } else {
                          final dur = (AppDateUtils.timeToMinutes(endCtrl.text) -
                                  AppDateUtils.timeToMinutes(startCtrl.text))
                              .clamp(15, 360);
                          await state.repo.updateGroup(
                            actor: state.currentUser!,
                            actorTeacherId: state.actorTeacherId,
                            group: QuranGroup(
                              id: existing.id,
                              name: nameCtrl.text,
                              code: codeCtrl.text,
                              teacherId: selectedTeacherId,
                              groupType: groupType,
                              educationLevel: levelCtrl.text,
                              daysOfWeek: selectedDays.toList(),
                              startTime: startCtrl.text,
                              endTime: endCtrl.text,
                              durationMinutes: dur,
                              meetingLink: linkCtrl.text.isEmpty ? null : linkCtrl.text,
                              status: status,
                              notes: notesCtrl.text.isEmpty ? null : notesCtrl.text,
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
                    child: Text(existing == null ? 'إنشاء الحلقة وتوليد جدولها' : 'حفظ التعديلات'),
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
      if (mounted) showAppSnack(context, 'تم حفظ بيانات الحلقة بنجاح');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AppState>().currentUser?.isAdmin ?? false;
    return Scaffold(
      appBar: AppBar(title: Text(isAdmin ? 'إدارة الحلقات' : 'حلقاتي')),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openGroupForm(),
              icon: const Icon(Icons.add),
              label: const Text('حلقة جديدة'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _groups.isEmpty
              ? EmptyStateWidget(
                  icon: Icons.groups_outlined,
                  title: 'لا توجد حلقات مسجلة',
                  subtitle: isAdmin
                      ? 'أنشئ أول حلقة وأسندها إلى أحد المحفظين.'
                      : 'لم يتم إسناد حلقات لحسابك بعد. تواصل مع مدير النظام.',
                  actionLabel: isAdmin ? 'إنشاء حلقة' : null,
                  onAction: isAdmin ? () => _openGroupForm() : null,
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _groups.length,
                    itemBuilder: (ctx, i) {
                      final g = _groups[i];
                      final count = _studentCounts[g.id] ?? 0;
                      final daysText = g.daysOfWeek.map(AppConstants.dayName).join('، ');
                      final statusColor = g.status == 'active'
                          ? AppTheme.success
                          : (g.status == 'paused' ? AppTheme.warning : Colors.grey);

                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => GroupDetailScreen(groupId: g.id),
                            ),
                          ).then((_) => _load()),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        g.name,
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    StatusBadge(
                                      label: AppConstants.groupStatusLabel(g.status),
                                      color: statusColor,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, size: 20),
                                      onPressed: () => _openGroupForm(existing: g),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    StatusBadge(
                                      label: AppConstants.typeLabel(g.groupType),
                                      color: g.groupType == 'child' ? AppTheme.accentGold : AppTheme.info,
                                    ),
                                    StatusBadge(label: 'كود: ${g.code}', color: AppTheme.primaryGreen),
                                    StatusBadge(label: '$count طالب', color: AppTheme.primaryGreenLight),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'المحفظ: ${_teacherNames[g.teacherId] ?? "-"} • المستوى: ${g.educationLevel}',
                                  style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$daysText • ${AppDateUtils.formatTimeArabic(g.startTime)} - ${AppDateUtils.formatTimeArabic(g.endTime)} (${g.durationMinutes} د)',
                                  style: const TextStyle(fontSize: 12.5, color: AppTheme.textPrimary),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
