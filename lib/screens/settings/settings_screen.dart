import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../database/app_database.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../services/security_service.dart';
import '../../services/sync_service.dart';
import '../../widgets/common_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _supaUrlCtrl = TextEditingController();
  final _supaKeyCtrl = TextEditingController();
  List<AuditLog> _auditLogs = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _supaUrlCtrl.dispose();
    _supaKeyCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final cfg = await SecurityService.readSupabaseConfig();
    if (cfg != null) {
      _supaUrlCtrl.text = cfg.url;
      _supaKeyCtrl.text = cfg.anonKey;
    }
    if (!mounted) return;
    final state = context.read<AppState>();
    if (state.currentUser!.isAdmin) {
      final logs = await state.repo.getAuditLogs(actor: state.currentUser!, limit: 30);
      if (mounted) setState(() => _auditLogs = logs);
    }
  }

  Future<void> _exportBackup() async {
    setState(() => _busy = true);
    try {
      final json = await AppDatabase.instance.exportBackupJson();
      final dir = await getTemporaryDirectory();
      final ts = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
      final file = File('${dir.path}/rafeeq_backup_$ts.json');
      await file.writeAsString(json, flush: true);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'نسخة احتياطية كاملة لتطبيق رفيق القرآن',
      );
      if (mounted) showAppSnack(context, 'تم إنشاء النسخة الاحتياطية بنجاح');
    } catch (e) {
      if (mounted) showAppSnack(context, 'فشل إنشاء النسخة الاحتياطية: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup() async {
    final confirm = await confirmDialog(
      context,
      title: 'استعادة نسخة احتياطية',
      message: 'سيتم استبدال البيانات الحالية بالبيانات الموجودة داخل ملف النسخة الاحتياطية. هل تريد المتابعة؟',
      confirmLabel: 'اختيار الملف',
      isDanger: true,
    );
    if (!confirm || !mounted) return;

    setState(() => _busy = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (picked == null || picked.files.single.path == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final content = await File(picked.files.single.path!).readAsString();
      final rows = await AppDatabase.instance.restoreBackupJson(content);
      if (mounted) {
        context.read<AppState>().notifyDataChanged();
        showAppSnack(context, 'تمت استعادة $rows سجل بنجاح');
      }
    } catch (e) {
      if (mounted) showAppSnack(context, 'فشل استعادة النسخة الاحتياطية: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveAndTestSupabase() async {
    setState(() => _busy = true);
    try {
      final res = await SyncService.testConnection(
        url: _supaUrlCtrl.text,
        anonKey: _supaKeyCtrl.text,
      );
      if (res.success) {
        await SecurityService.saveSupabaseConfig(
          url: _supaUrlCtrl.text,
          anonKey: _supaKeyCtrl.text,
        );
      }
      if (mounted) showAppSnack(context, res.message, isError: !res.success);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runSyncNow() async {
    setState(() => _busy = true);
    try {
      final res = await context.read<AppState>().triggerSync();
      if (mounted) showAppSnack(context, res.message, isError: !res.success);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isAdmin = state.currentUser!.isAdmin;

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات والنسخ الاحتياطي')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          if (isAdmin) ...[
            const SectionHeader(title: 'النسخ الاحتياطي والاستعادة (مجاني بالكامل)'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'احتفظ بنسخة JSON دورية من جميع الجداول (الطلاب، المحفظين، الحلقات، الحفظ، المراجعة، الحضور، التقارير) لحمايتها عند فقدان الجهاز.',
                      style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _busy ? null : _exportBackup,
                      icon: const Icon(Icons.backup_rounded),
                      label: const Text('إنشاء ومشاركة نسخة احتياطية JSON'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _restoreBackup,
                      icon: const Icon(Icons.restore_rounded),
                      label: const Text('استعادة من ملف نسخة احتياطية'),
                    ),
                  ],
                ),
              ),
            ),
            const SectionHeader(title: 'المزامنة السحابية الاختيارية (Supabase المجاني)'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'العمليات المحلية بانتظار المزامنة: ${state.pendingSyncCount}\n'
                      'يعمل التطبيق 100% دون إنترنت. لربط مزامنة سحابية مجانية بين عدة أجهزة، أدخل رابط مشروع Supabase ومفتاح Anon العام فقط (لا تستخدم service_role أبدًا).',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _supaUrlCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Supabase Project URL',
                        hintText: 'https://xxxx.supabase.co',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _supaKeyCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Supabase Anon Key (العام فقط)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _busy ? null : _saveAndTestSupabase,
                            child: const Text('اختبار وحفظ الربط'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _busy ? null : _runSyncNow,
                            icon: const Icon(Icons.sync_rounded, size: 18),
                            label: const Text('مزامنة الآن'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SectionHeader(title: 'الحدود والتكاليف الخارجية (شفافية كاملة)'),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                '• قاعدة البيانات المحلية (SQLite): مجانية بالكامل مدى الحياة ودون أي حدود استخدام أو اشتراكات.\n'
                '• رسائل واتساب والتقارير PDF/Excel والإشعارات المحلية: مجانية 100% وتعتمد على خدمات Android الرسمية دون أي API مدفوعة.\n'
                '• الخطة المجانية الاختيارية في Supabase (عند تفعيلها): محدودة حاليًا بحجم قاعدة بيانات يقارب 500MB وقد يتم إيقاف المشروع مؤقتًا بعد فترة خمول (7 أيام)، وقد تتغير سياسات التسعير مستقبلًا، لذا لا يُنصح بالاعتماد عليها كمصدر وحيد دون نسخ احتياطي دوري.',
                style: TextStyle(fontSize: 12.5, height: 1.55),
              ),
            ),
          ),
          if (isAdmin && _auditLogs.isNotEmpty) ...[
            const SectionHeader(title: 'سجل التدقيق والعمليات المهمة'),
            ..._auditLogs.map((l) => Card(
                  child: ListTile(
                    dense: true,
                    leading: const Icon(Icons.security_rounded, size: 20, color: AppTheme.primaryGreen),
                    title: Text(l.summary, style: const TextStyle(fontSize: 12.5)),
                    subtitle: Text('${l.userRole} • ${AppDateUtils.formatArabicDate(l.createdAt)}',
                        style: const TextStyle(fontSize: 11)),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}
