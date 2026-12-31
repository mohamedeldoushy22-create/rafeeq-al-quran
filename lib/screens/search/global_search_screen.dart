import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/data/quran_data.dart';
import '../../core/utils/date_utils.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../services/app_repository.dart';
import '../../widgets/common_widgets.dart';
import '../students/student_detail_screen.dart';

class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  final _queryCtrl = TextEditingController();
  List<Teacher> _teachers = [];
  List<QuranGroup> _groups = [];
  List<Student> _results = [];

  String? _teacherId;
  String? _groupId;
  int? _surahNumber;
  String? _sessionDate;
  String? _attendanceStatus;
  String? _memLevel;
  String? _assignStatus;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _initFilters();
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  Future<void> _initFilters() async {
    final state = context.read<AppState>();
    final t = await state.repo.getTeachers(actor: state.currentUser!, actorTeacherId: state.actorTeacherId);
    final g = await state.repo.getGroups(actor: state.currentUser!, actorTeacherId: state.actorTeacherId);
    if (mounted) {
      setState(() {
        _teachers = t;
        _groups = g;
      });
      await _runSearch();
    }
  }

  Future<void> _runSearch() async {
    final state = context.read<AppState>();
    setState(() => _loading = true);
    final res = await state.repo.searchStudentsAdvanced(
      actor: state.currentUser!,
      actorTeacherId: state.actorTeacherId,
      filter: SearchFilter(
        query: _queryCtrl.text,
        teacherId: _teacherId,
        groupId: _groupId,
        surahNumber: _surahNumber,
        sessionDate: _sessionDate,
        attendanceStatus: _attendanceStatus,
        memorizationLevel: _memLevel,
        assignmentStatus: _assignStatus,
      ),
    );
    if (mounted) {
      setState(() {
        _results = res;
        _loading = false;
      });
    }
  }

  void _resetFilters() {
    setState(() {
      _queryCtrl.clear();
      _teacherId = null;
      _groupId = null;
      _surahNumber = null;
      _sessionDate = null;
      _attendanceStatus = null;
      _memLevel = null;
      _assignStatus = null;
    });
    _runSearch();
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AppState>().currentUser!.isAdmin;
    return Scaffold(
      appBar: AppBar(
        title: const Text('البحث الشامل والفلترة'),
        actions: [
          IconButton(tooltip: 'مسح الفلاتر', icon: const Icon(Icons.filter_alt_off_outlined), onPressed: _resetFilters),
        ],
      ),
      body: Column(
        children: [
          ExpansionTile(
            initiallyExpanded: true,
            title: const Text('عناصر البحث والفلترة المتعددة', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            children: [
              TextField(
                controller: _queryCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم الطالب أو رقم الهاتف أو ولي الأمر',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (_) => _runSearch(),
              ),
              const SizedBox(height: 8),
              Row(children: [
                if (isAdmin)
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: _teacherId,
                      decoration: const InputDecoration(labelText: 'المحفظ'),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('الكل')),
                        ..._teachers.map((t) => DropdownMenuItem(value: t.id, child: Text(t.fullName))),
                      ],
                      onChanged: (v) {
                        setState(() => _teacherId = v);
                        _runSearch();
                      },
                    ),
                  ),
                if (isAdmin) const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _groupId,
                    decoration: const InputDecoration(labelText: 'الحلقة'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('الكل')),
                      ..._groups.map((g) => DropdownMenuItem(value: g.id, child: Text(g.name))),
                    ],
                    onChanged: (v) {
                      setState(() => _groupId = v);
                      _runSearch();
                    },
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    initialValue: _surahNumber,
                    decoration: const InputDecoration(labelText: 'السورة'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('الكل')),
                      ...QuranData.surahs.map((s) => DropdownMenuItem(value: s.number, child: Text('${s.number}. ${s.name}'))),
                    ],
                    onChanged: (v) {
                      setState(() => _surahNumber = v);
                      _runSearch();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _attendanceStatus,
                    decoration: const InputDecoration(labelText: 'حالة الحضور'),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('الكل')),
                      DropdownMenuItem(value: 'present', child: Text('حاضر')),
                      DropdownMenuItem(value: 'late', child: Text('متأخر')),
                      DropdownMenuItem(value: 'absent_excused', child: Text('غائب بعذر')),
                      DropdownMenuItem(value: 'absent_unexcused', child: Text('غائب بدون عذر')),
                    ],
                    onChanged: (v) {
                      setState(() => _attendanceStatus = v);
                      _runSearch();
                    },
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _assignStatus,
                    decoration: const InputDecoration(labelText: 'حالة الواجبات'),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('الكل')),
                      DropdownMenuItem(value: 'not_started', child: Text('لم يبدأ')),
                      DropdownMenuItem(value: 'in_progress', child: Text('قيد التنفيذ')),
                      DropdownMenuItem(value: 'completed', child: Text('مكتمل')),
                      DropdownMenuItem(value: 'late', child: Text('متأخر')),
                    ],
                    onChanged: (v) {
                      setState(() => _assignStatus = v);
                      _runSearch();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final p = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2035),
                      );
                      if (p != null) {
                        setState(() => _sessionDate = AppDateUtils.isoDate(p));
                        _runSearch();
                      }
                    },
                    icon: const Icon(Icons.date_range, size: 18),
                    label: Text(_sessionDate ?? 'تاريخ الحصة', style: const TextStyle(fontSize: 12)),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                initialValue: _memLevel,
                decoration: const InputDecoration(labelText: 'مستوى الحفظ'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('الكل')),
                  ...AppConstants.memorizationLevels.map((l) => DropdownMenuItem(value: l, child: Text(l))),
                ],
                onChanged: (v) {
                  setState(() => _memLevel = v);
                  _runSearch();
                },
              ),
            ],
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              children: [
                Text('النتائج: ${_results.length}', style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _results.isEmpty
                    ? const EmptyStateWidget(
                        icon: Icons.search_off_rounded,
                        title: 'لا توجد نتائج مطابقة',
                        subtitle: 'جرّب تعديل أو إزالة بعض الفلاتر.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        itemCount: _results.length,
                        itemBuilder: (ctx, i) {
                          final s = _results[i];
                          return Card(
                            child: ListTile(
                              title: Text(s.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                              subtitle: Text(
                                '${s.memorizationLevel} • المحفوظ: ${s.memorizedAyahsCount} آية • ${QuranData.getSurahName(s.lastSurahNumber)}',
                              ),
                              trailing: const Icon(Icons.chevron_left),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => StudentDetailScreen(studentId: s.id)),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
