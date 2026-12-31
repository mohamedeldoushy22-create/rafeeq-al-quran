import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/data/quran_data.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../providers/app_state.dart';
import '../../services/app_repository.dart';
import '../../widgets/common_widgets.dart';
import '../groups/group_detail_screen.dart';
import '../notifications/notifications_screen.dart';
import '../reports/reports_screen.dart';
import '../search/global_search_screen.dart';
import '../students/student_detail_screen.dart';
import '../whatsapp/whatsapp_screen.dart';

class TeacherDashboardScreen extends StatefulWidget {
  final ValueChanged<int> onNavigateTab;
  const TeacherDashboardScreen({super.key, required this.onNavigateTab});

  @override
  State<TeacherDashboardScreen> createState() => _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState extends State<TeacherDashboardScreen> {
  TeacherDashboardStats? _stats;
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
    final teacherId = state.actorTeacherId;
    if (user == null || teacherId == null) return;
    setState(() => _loading = true);
    try {
      final stats = await state.repo.getTeacherDashboardStats(actor: user, teacherId: teacherId);
      if (mounted) {
        setState(() {
          _stats = stats;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser!;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('السلام عليكم، ${user.fullName}'),
            const Text(
              'لوحة المحفظ اليومية',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: Color(0xFFEAE5D6)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'بحث',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const GlobalSearchScreen()),
            ),
          ),
          Stack(
            children: [
              IconButton(
                tooltip: 'التنبيهات',
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                ),
              ),
              if (state.unreadNotifications > 0)
                Positioned(
                  left: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: AppTheme.danger, shape: BoxShape.circle),
                    child: Text(
                      '${state.unreadNotifications}',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading || _stats == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_stats!.nextSession != null) ...[
                    Container(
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
                          const Row(
                            children: [
                              Icon(Icons.access_time_filled, color: AppTheme.accentGold, size: 18),
                              SizedBox(width: 6),
                              Text(
                                'الحصة القادمة',
                                style: TextStyle(color: AppTheme.accentGold, fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _stats!.nextSession!.title,
                            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${AppDateUtils.formatArabicDate(_stats!.nextSession!.sessionDate)} • ${AppDateUtils.formatTimeArabic(_stats!.nextSession!.startTime)} - ${AppDateUtils.formatTimeArabic(_stats!.nextSession!.endTime)}',
                            style: const TextStyle(color: Color(0xFFEAE5D6), fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.accentGold,
                              foregroundColor: AppTheme.primaryGreenDark,
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => GroupDetailScreen(
                                    groupId: _stats!.nextSession!.groupId,
                                    initialSessionId: _stats!.nextSession!.id,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('فتح الحلقة وبدء الحضور'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.5,
                    children: [
                      StatCard(
                        label: 'حلقاتي',
                        value: '${_stats!.groupsCount}',
                        icon: Icons.groups_outlined,
                        onTap: () => widget.onNavigateTab(1),
                      ),
                      StatCard(
                        label: 'طلابي',
                        value: '${_stats!.studentsCount}',
                        icon: Icons.school_outlined,
                        color: AppTheme.info,
                        onTap: () => widget.onNavigateTab(2),
                      ),
                      StatCard(
                        label: 'طلاب لديهم واجبات',
                        value: '${_stats!.studentsWithPendingAssignments}',
                        icon: Icons.assignment_outlined,
                        color: AppTheme.accentGold,
                      ),
                      StatCard(
                        label: 'واجبات متأخرة',
                        value: '${_stats!.overdueAssignmentsCount}',
                        icon: Icons.warning_amber_rounded,
                        color: _stats!.overdueAssignmentsCount > 0 ? AppTheme.danger : AppTheme.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ReportsScreen()),
                          ),
                          icon: const Icon(Icons.bar_chart_rounded),
                          label: const Text('تقارير طلابي'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const WhatsAppScreen()),
                          ),
                          icon: const Icon(Icons.chat_rounded),
                          label: const Text('رسائل واتساب'),
                        ),
                      ),
                    ],
                  ),
                  const SectionHeader(title: 'جدول اليوم'),
                  if (_stats!.todaySessions.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('لا توجد حصص مجدولة لليوم.', textAlign: TextAlign.center),
                      ),
                    )
                  else
                    ..._stats!.todaySessions.map((s) => Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: AppTheme.accentGoldSoft,
                              child: Icon(Icons.menu_book_rounded, color: AppTheme.primaryGreen),
                            ),
                            title: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text(
                              '${AppDateUtils.formatTimeArabic(s.startTime)} - ${AppDateUtils.formatTimeArabic(s.endTime)} • ${AppConstants.sessionStatusLabel(s.status)}',
                            ),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => GroupDetailScreen(
                                  groupId: s.groupId,
                                  initialSessionId: s.id,
                                ),
                              ),
                            ),
                          ),
                        )),
                  if (_stats!.frequentlyAbsentStudents.isNotEmpty) ...[
                    const SectionHeader(title: 'طلاب كثيرو الغياب (آخر 30 يومًا)'),
                    ..._stats!.frequentlyAbsentStudents.map((st) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.person_off_outlined, color: AppTheme.danger),
                            title: Text(st.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text('ولي الأمر: ${st.parentName ?? "-"} • ${st.preferredContactPhone}'),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => StudentDetailScreen(studentId: st.id),
                              ),
                            ),
                          ),
                        )),
                  ],
                  if (_stats!.recentMemorizations.isNotEmpty) ...[
                    const SectionHeader(title: 'آخر عمليات التسميع والحفظ'),
                    ..._stats!.recentMemorizations.map((m) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.auto_awesome, color: AppTheme.primaryGreen),
                            title: Text('سورة ${QuranData.getSurahName(m.surahNumber)} (${m.ayahFrom}-${m.ayahTo})'),
                            subtitle: Text(
                              '${AppDateUtils.formatArabicDate(m.recordDate)} • ${AppConstants.masteryLabel(m.masteryLevel)} • الدرجة ${m.score}/10',
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => StudentDetailScreen(studentId: m.studentId),
                              ),
                            ),
                          ),
                        )),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
      ),
    );
  }
}
