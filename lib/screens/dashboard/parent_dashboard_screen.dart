import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/quran_data.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../students/student_detail_screen.dart';

/// Expandable Parent portal dashboard displaying linked children's schedules,
/// memorization, attendance, assignments, and monthly reports (read-only).
class ParentDashboardScreen extends StatefulWidget {
  const ParentDashboardScreen({super.key});

  @override
  State<ParentDashboardScreen> createState() => _ParentDashboardScreenState();
}

class _ParentDashboardScreenState extends State<ParentDashboardScreen> {
  List<Student> _children = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final parent = state.currentParent;
    if (parent == null) {
      setState(() => _loading = false);
      return;
    }
    final kids = await state.repo.getStudentsForParent(parent.id);
    if (mounted) {
      setState(() {
        _children = kids;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().currentUser!;
    return Scaffold(
      appBar: AppBar(title: Text('بوابة ولي الأمر - ${user.fullName}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _children.isEmpty
              ? const EmptyStateWidget(
                  icon: Icons.family_restroom_rounded,
                  title: 'لا يوجد طلاب مرتبطون بهذا الحساب',
                  subtitle: 'تواصل مع مدير النظام لربط أبنائك بحسابك.',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _children.length,
                    itemBuilder: (ctx, i) {
                      final s = _children[i];
                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppTheme.accentGoldSoft,
                            child: Icon(Icons.school_rounded, color: AppTheme.primaryGreen),
                          ),
                          title: Text(s.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            'المحفوظ: ${s.memorizedAyahsCount} آية • آخر سورة: ${QuranData.getSurahName(s.lastSurahNumber)}',
                          ),
                          trailing: const Icon(Icons.chevron_left),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StudentDetailScreen(studentId: s.id),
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
