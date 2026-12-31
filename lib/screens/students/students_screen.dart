import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/data/quran_data.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';
import 'student_detail_screen.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final _searchCtrl = TextEditingController();
  List<Student> _students = [];
  Map<String, String> _groupNames = {};
  Map<String, String> _teacherNames = {};
  bool _loading = true;
  int _lastVersion = -1;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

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
    final students = await state.repo.getStudents(
      actor: user,
      actorTeacherId: state.actorTeacherId,
      searchQuery: _searchCtrl.text,
    );

    if (mounted) {
      setState(() {
        _groupNames = {for (final g in groups) g.id: g.name};
        _teacherNames = {for (final t in teachers) t.id: t.fullName};
        _students = students;
        _loading = false;
      });
    }
  }

  Future<void> _openAddStudent() async {
    final state = context.read<AppState>();
    final user = state.currentUser!;
    final teachers = await state.repo.getTeachers(actor: user, actorTeacherId: state.actorTeacherId);
    final groups = await state.repo.getGroups(actor: user, actorTeacherId: state.actorTeacherId);

    if (user.isAdmin && teachers.isEmpty) {
      if (mounted) showAppSnack(context, 'أضف محفظًا أولًا قبل إضافة الطلاب.', isError: true);
      return;
    }

    final nameCtrl = TextEditingController();
    final ageCtrl = TextEditingController(text: '10');
    final phoneCtrl = TextEditingController();
    final parentNameCtrl = TextEditingController();
    final parentPhoneCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String studentType = AppConstants.typeChild;
    String memLevel = AppConstants.memorizationLevels.first;
    String tajweedLevel = AppConstants.tajweedLevels.first;
    String? teacherId = user.isTeacher ? state.actorTeacherId : teachers.first.id;
    String? groupId = groups.isNotEmpty ? groups.first.id : null;
    String? photoPath;
    final formKey = GlobalKey<FormState>();

    if (!mounted) return;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final filteredGroups = groups.where((g) => teacherId == null || g.teacherId == teacherId).toList();
          if (groupId != null && !filteredGroups.any((g) => g.id == groupId)) {
            groupId = filteredGroups.isNotEmpty ? filteredGroups.first.id : null;
          }
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 18,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('إضافة طالب جديد',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    Center(
                      child: GestureDetector(
                        onTap: () async {
                          final img = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 400,
                            imageQuality: 80,
                          );
                          if (img != null) setModal(() => photoPath = img.path);
                        },
                        child: CircleAvatar(
                          radius: 34,
                          backgroundColor: AppTheme.accentGoldSoft,
                          backgroundImage: photoPath != null ? FileImage(File(photoPath!)) : null,
                          child: photoPath == null
                              ? const Icon(Icons.add_a_photo_outlined, color: AppTheme.primaryGreen)
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'الاسم الكامل للطالب *'),
                      validator: (v) => (v == null || v.trim().length < 2) ? 'أدخل اسم الطالب' : null,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: studentType,
                            decoration: const InputDecoration(labelText: 'الفئة *'),
                            items: const [
                              DropdownMenuItem(value: 'child', child: Text('طفل')),
                              DropdownMenuItem(value: 'adult', child: Text('بالغ')),
                            ],
                            onChanged: (v) {
                              if (v != null) {
                                setModal(() {
                                  studentType = v;
                                  if (v == 'adult' && ageCtrl.text == '10') ageCtrl.text = '25';
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: ageCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'العمر *'),
                            validator: (v) => (int.tryParse(v ?? '') == null) ? 'أدخل رقمًا' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'رقم هاتف الطالب'),
                    ),
                    if (studentType == AppConstants.typeChild) ...[
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: parentNameCtrl,
                        decoration: const InputDecoration(labelText: 'اسم ولي الأمر *'),
                        validator: (v) =>
                            studentType == 'child' && (v == null || v.trim().isEmpty)
                                ? 'أدخل اسم ولي الأمر'
                                : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: parentPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'رقم ولي الأمر *'),
                        validator: (v) =>
                            studentType == 'child' && (v == null || v.trim().isEmpty)
                                ? 'أدخل رقم ولي الأمر'
                                : null,
                      ),
                    ],
                    if (user.isAdmin) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: teacherId,
                        decoration: const InputDecoration(labelText: 'المحفظ المسؤول *'),
                        items: teachers
                            .map((t) => DropdownMenuItem(value: t.id, child: Text(t.fullName)))
                            .toList(),
                        onChanged: (v) => setModal(() => teacherId = v),
                      ),
                    ],
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String?>(
                      initialValue: groupId,
                      decoration: const InputDecoration(labelText: 'الحلقة الحالية'),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('بدون حلقة حاليًا')),
                        ...filteredGroups
                            .map((g) => DropdownMenuItem(value: g.id, child: Text(g.name))),
                      ],
                      onChanged: (v) => setModal(() => groupId = v),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: memLevel,
                      decoration: const InputDecoration(labelText: 'مستوى الحفظ'),
                      items: AppConstants.memorizationLevels
                          .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModal(() => memLevel = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: tajweedLevel,
                      decoration: const InputDecoration(labelText: 'مستوى التجويد'),
                      items: AppConstants.tajweedLevels
                          .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModal(() => tajweedLevel = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'ملاحظات خاصة'),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        try {
                          await state.repo.createStudent(
                            actor: user,
                            actorTeacherId: state.actorTeacherId,
                            fullName: nameCtrl.text,
                            photoPath: photoPath,
                            age: int.tryParse(ageCtrl.text) ?? 0,
                            phone: phoneCtrl.text,
                            parentName: parentNameCtrl.text.isEmpty ? null : parentNameCtrl.text,
                            parentPhone: parentPhoneCtrl.text.isEmpty ? null : parentPhoneCtrl.text,
                            studentType: studentType,
                            teacherId: teacherId,
                            groupId: groupId,
                            memorizationLevel: memLevel,
                            tajweedLevel: tajweedLevel,
                            notes: notesCtrl.text.isEmpty ? null : notesCtrl.text,
                          );
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } catch (e) {
                          if (ctx.mounted) showAppSnack(ctx, '$e', isError: true);
                        }
                      },
                      child: const Text('حفظ ملف الطالب'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (saved == true && mounted) {
      context.read<AppState>().notifyDataChanged();
      await _load();
      if (mounted) showAppSnack(context, 'تم إضافة الطالب بنجاح');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().currentUser!;
    final canAdd = user.isAdmin || (context.watch<AppState>().currentTeacher?.canAddStudents ?? false);

    return Scaffold(
      appBar: AppBar(title: const Text('الطلاب')),
      floatingActionButton: canAdd
          ? FloatingActionButton.extended(
              onPressed: _openAddStudent,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('طالب جديد'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'ابحث باسم الطالب أو رقم الهاتف أو ولي الأمر...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          _load();
                        },
                      )
                    : null,
              ),
              onChanged: (_) => _load(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _students.isEmpty
                    ? EmptyStateWidget(
                        icon: Icons.school_outlined,
                        title: 'لا يوجد طلاب',
                        subtitle: 'أضف أول طالب (طفل أو بالغ) لبدء متابعة الحفظ والمراجعة.',
                        actionLabel: canAdd ? 'إضافة طالب' : null,
                        onAction: canAdd ? _openAddStudent : null,
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(14),
                          itemCount: _students.length,
                          itemBuilder: (ctx, i) {
                            final s = _students[i];
                            return Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: AppTheme.accentGoldSoft,
                                  backgroundImage: (s.photoPath != null && File(s.photoPath!).existsSync())
                                      ? FileImage(File(s.photoPath!))
                                      : null,
                                  child: (s.photoPath == null || !File(s.photoPath!).existsSync())
                                      ? Text(
                                          s.fullName.isNotEmpty ? s.fullName.characters.first : 'ط',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.primaryGreen,
                                          ),
                                        )
                                      : null,
                                ),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(s.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                                    ),
                                    StatusBadge(
                                      label: AppConstants.studentTypeLabel(s.studentType),
                                      color: s.studentType == 'child' ? AppTheme.accentGold : AppTheme.info,
                                    ),
                                  ],
                                ),
                                subtitle: Text(
                                  '${_groupNames[s.currentGroupId] ?? "بدون حلقة"} • المحفظ: ${_teacherNames[s.currentTeacherId] ?? "-"}\n'
                                  'المحفوظ: ${s.memorizedAyahsCount} آية • آخر سورة: ${QuranData.getSurahName(s.lastSurahNumber)}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                isThreeLine: true,
                                trailing: const Icon(Icons.chevron_left),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => StudentDetailScreen(studentId: s.id),
                                  ),
                                ).then((_) => _load()),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
