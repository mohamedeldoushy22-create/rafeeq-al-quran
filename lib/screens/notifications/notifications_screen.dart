import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    setState(() => _loading = true);
    await state.repo.refreshSmartNotifications(
      actor: state.currentUser!,
      actorTeacherId: state.actorTeacherId,
    );
    final items = await state.repo.getNotifications(actor: state.currentUser!);
    await state.refreshCounters();
    if (mounted) {
      setState(() {
        _items = items;
        _loading = false;
      });
    }
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'frequent_absence':
        return Icons.person_off_outlined;
      case 'overdue_assignments':
        return Icons.assignment_late_outlined;
      case 'missed_attendance':
        return Icons.fact_check_outlined;
      case 'monthly_report_reminder':
        return Icons.picture_as_pdf_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التنبيهات والإشعارات'),
        actions: [
          IconButton(
            tooltip: 'تحديد الكل كمقروء',
            icon: const Icon(Icons.done_all_rounded),
            onPressed: () async {
              final state = context.read<AppState>();
              await state.repo.markAllNotificationsRead(state.currentUser!);
              await _load();
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const EmptyStateWidget(
                  icon: Icons.notifications_none_rounded,
                  title: 'لا توجد تنبيهات حاليًا',
                  subtitle: 'سيظهر هنا أي تذكير بموعد حلقة أو غياب متكرر أو واجب متأخر أو تقرير شهري.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: _items.length,
                  itemBuilder: (ctx, i) {
                    final n = _items[i];
                    return Card(
                      color: n.isRead ? Colors.white : AppTheme.accentGoldSoft.withValues(alpha: 0.45),
                      child: ListTile(
                        leading: Icon(_iconFor(n.notificationType), color: AppTheme.primaryGreen),
                        title: Text(
                          n.title,
                          style: TextStyle(
                            fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${n.body}\n${AppDateUtils.formatArabicDate(n.createdAt)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        isThreeLine: true,
                        onTap: () async {
                          await context.read<AppState>().repo.markNotificationRead(n.id);
                          await _load();
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
