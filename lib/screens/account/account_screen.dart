import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../notifications/notifications_screen.dart';
import '../parents/parents_screen.dart';
import '../reports/reports_screen.dart';
import '../settings/settings_screen.dart';
import '../teachers/teachers_screen.dart';
import '../whatsapp/whatsapp_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _changePassword(BuildContext context) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تغيير كلمة المرور'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'كلمة المرور الجديدة (6 أحرف فأكثر)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تحديث')),
        ],
      ),
    );
    if (ok == true && ctrl.text.length >= 6 && context.mounted) {
      final state = context.read<AppState>();
      await state.repo.changePassword(
        actor: state.currentUser!,
        targetUserId: state.currentUser!.id,
        newPassword: ctrl.text,
      );
      if (context.mounted) showAppSnack(context, 'تم تحديث كلمة المرور بنجاح');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser!;

    return Scaffold(
      appBar: AppBar(title: const Text('حسابي')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.dividerColor),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: AppTheme.primaryGreen,
                  child: Icon(Icons.person_rounded, color: AppTheme.accentGold, size: 32),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.fullName,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text('@${user.username} • ${AppConstants.roleLabel(user.role)}',
                          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                      Text(AppDateUtils.currentCairoOffsetLabel(),
                          style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (!user.isParent) ...[
            if (user.isAdmin)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.supervisor_account_rounded, color: AppTheme.primaryGreen),
                  title: const Text('إدارة المحفظين'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TeachersScreen())),
                ),
              ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.family_restroom_rounded, color: AppTheme.primaryGreen),
                title: const Text('أولياء الأمور'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ParentsScreen())),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.bar_chart_rounded, color: AppTheme.primaryGreen),
                title: const Text('التقارير والإحصائيات'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen())),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.chat_rounded, color: AppTheme.primaryGreen),
                title: const Text('رسائل واتساب الجاهزة'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WhatsAppScreen())),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.notifications_outlined, color: AppTheme.primaryGreen),
                title: const Text('التنبيهات والإشعارات'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.settings_rounded, color: AppTheme.primaryGreen),
                title: const Text('الإعدادات والنسخ الاحتياطي والمزامنة'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
              ),
            ),
          ],
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_reset_rounded, color: AppTheme.info),
              title: const Text('تغيير كلمة المرور'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => _changePassword(context),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.danger,
              side: const BorderSide(color: AppTheme.danger),
            ),
            onPressed: () async {
              final ok = await confirmDialog(
                context,
                title: 'تسجيل الخروج',
                message: 'هل تريد تسجيل الخروج من حسابك الحالي؟',
                confirmLabel: 'خروج',
                isDanger: true,
              );
              if (ok && context.mounted) {
                await context.read<AppState>().logout();
              }
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('تسجيل الخروج'),
          ),
        ],
      ),
    );
  }
}
