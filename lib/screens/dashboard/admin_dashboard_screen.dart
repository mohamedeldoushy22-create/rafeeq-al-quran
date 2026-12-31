import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../providers/app_state.dart';
import '../../services/app_repository.dart';
import '../../widgets/common_widgets.dart';
import '../notifications/notifications_screen.dart';
import '../parents/parents_screen.dart';
import '../reports/reports_screen.dart';
import '../search/global_search_screen.dart';
import '../settings/settings_screen.dart';
import '../teachers/teachers_screen.dart';
import '../whatsapp/whatsapp_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  final ValueChanged<int> onNavigateTab;
  const AdminDashboardScreen({super.key, required this.onNavigateTab});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  AdminDashboardStats? _stats;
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
    try {
      final stats = await state.repo.getAdminDashboardStats(actor: user);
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
            Text('أهلًا، ${user.fullName}'),
            const Text(
              'لوحة تحكم مدير النظام',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: Color(0xFFEAE5D6)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'بحث شامل',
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
                  // Date & timezone banner
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.accentGoldSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.accentGold.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.today_rounded, color: AppTheme.primaryGreen, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${AppDateUtils.formatArabicDateWithDay(AppDateUtils.nowCairo())} • ${AppDateUtils.currentCairoOffsetLabel()}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SectionHeader(title: 'نظرة عامة على المركز'),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.42,
                    children: [
                      StatCard(
                        label: 'المحفظون (${_stats!.activeTeachers} نشط)',
                        value: '${_stats!.totalTeachers}',
                        icon: Icons.person_outline_rounded,
                        color: AppTheme.primaryGreen,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const TeachersScreen()),
                        ),
                      ),
                      StatCard(
                        label: 'إجمالي الطلاب النشطين',
                        value: '${_stats!.totalStudents}',
                        icon: Icons.school_outlined,
                        color: AppTheme.info,
                        onTap: () => widget.onNavigateTab(2),
                      ),
                      StatCard(
                        label: 'الحلقات (${_stats!.activeGroups} نشطة / ${_stats!.pausedGroups} متوقفة)',
                        value: '${_stats!.totalGroups}',
                        icon: Icons.groups_outlined,
                        color: AppTheme.accentGold,
                        onTap: () => widget.onNavigateTab(1),
                      ),
                      StatCard(
                        label: 'حصص اليوم',
                        value: '${_stats!.todaySessionsCount}',
                        icon: Icons.event_available_rounded,
                        color: AppTheme.primaryGreenLight,
                        onTap: () => widget.onNavigateTab(3),
                      ),
                      StatCard(
                        label: 'حضور اليوم / غياب / تأخير',
                        value: '${_stats!.presentToday}/${_stats!.absentToday}/${_stats!.lateToday}',
                        icon: Icons.fact_check_outlined,
                        color: AppTheme.success,
                      ),
                      StatCard(
                        label: 'نسبة الالتزام هذا الشهر',
                        value: '${_stats!.monthlyAttendanceRate.toStringAsFixed(0)}%',
                        icon: Icons.trending_up_rounded,
                        color: _stats!.monthlyAttendanceRate >= 80
                            ? AppTheme.success
                            : AppTheme.warning,
                      ),
                      StatCard(
                        label: 'آيات الحفظ الجديد (الشهر)',
                        value: '${_stats!.totalNewMemAyahsThisMonth}',
                        icon: Icons.menu_book_rounded,
                        color: AppTheme.primaryGreen,
                      ),
                      StatCard(
                        label: 'آيات المراجعة (الشهر)',
                        value: '${_stats!.totalRevisionAyahsThisMonth}',
                        icon: Icons.repeat_rounded,
                        color: AppTheme.info,
                      ),
                    ],
                  ),
                  const SectionHeader(title: 'أدوات الإدارة السريعة'),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.05,
                    children: [
                      _QuickActionTile(
                        icon: Icons.supervisor_account_rounded,
                        label: 'المحفظون',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const TeachersScreen()),
                        ),
                      ),
                      _QuickActionTile(
                        icon: Icons.family_restroom_rounded,
                        label: 'أولياء الأمور',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ParentsScreen()),
                        ),
                      ),
                      _QuickActionTile(
                        icon: Icons.bar_chart_rounded,
                        label: 'التقارير',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ReportsScreen()),
                        ),
                      ),
                      _QuickActionTile(
                        icon: Icons.chat_rounded,
                        label: 'رسائل واتساب',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const WhatsAppScreen()),
                        ),
                      ),
                      _QuickActionTile(
                        icon: Icons.search_rounded,
                        label: 'بحث متقدم',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const GlobalSearchScreen()),
                        ),
                      ),
                      _QuickActionTile(
                        icon: Icons.settings_rounded,
                        label: 'الإعدادات والنسخ',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SettingsScreen()),
                        ),
                      ),
                    ],
                  ),
                  if (_stats!.overdueAssignmentsCount > 0 ||
                      _stats!.alertsCount > 0 ||
                      _stats!.pendingSyncCount > 0) ...[
                    const SectionHeader(title: 'تنبيهات ومهام تحتاج إلى متابعة'),
                    if (_stats!.overdueAssignmentsCount > 0)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.assignment_late_outlined, color: AppTheme.danger),
                          title: const Text('واجبات متأخرة'),
                          subtitle: Text('يوجد ${_stats!.overdueAssignmentsCount} واجب متأخر على مستوى المركز'),
                        ),
                      ),
                    if (_stats!.alertsCount > 0)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.notifications_active_outlined, color: AppTheme.warning),
                          title: const Text('تنبيهات غير مقروءة'),
                          subtitle: Text('لديك ${_stats!.alertsCount} تنبيه يحتاج للمراجعة'),
                          trailing: const Icon(Icons.chevron_left),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                          ),
                        ),
                      ),
                    if (_stats!.pendingSyncCount > 0)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.cloud_upload_outlined, color: AppTheme.info),
                          title: const Text('عمليات بانتظار المزامنة'),
                          subtitle: Text('${_stats!.pendingSyncCount} سجل محفوظ محليًا (يعمل دون إنترنت)'),
                          trailing: const Icon(Icons.chevron_left),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const SettingsScreen()),
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.dividerColor),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppTheme.primaryGreen, size: 26),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }
}
