import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../services/whatsapp_service.dart';
import '../../widgets/common_widgets.dart';
import '../students/student_detail_screen.dart';

class ParentsScreen extends StatefulWidget {
  const ParentsScreen({super.key});

  @override
  State<ParentsScreen> createState() => _ParentsScreenState();
}

class _ParentsScreenState extends State<ParentsScreen> {
  List<ParentRecord> _parents = [];
  Map<String, List<Student>> _childrenByParent = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    setState(() => _loading = true);
    final list = await state.repo.getParents(
      actor: state.currentUser!,
      actorTeacherId: state.actorTeacherId,
    );
    final Map<String, List<Student>> kids = {};
    for (final p in list) {
      kids[p.id] = await state.repo.getStudentsForParent(p.id);
    }
    if (mounted) {
      setState(() {
        _parents = list;
        _childrenByParent = kids;
        _loading = false;
      });
    }
  }

  Future<void> _addParent() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    bool createLogin = false;
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController();

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 18,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('إضافة ولي أمر', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'الاسم الكامل *')),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'رقم الهاتف / واتساب *'),
                ),
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'ملاحظات')),
                if (context.read<AppState>().currentUser!.isAdmin) ...[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('تفعيل حساب دخول لولي الأمر'),
                    value: createLogin,
                    onChanged: (v) => setModal(() => createLogin = v),
                  ),
                  if (createLogin) ...[
                    TextField(controller: userCtrl, decoration: const InputDecoration(labelText: 'اسم المستخدم *')),
                    const SizedBox(height: 8),
                    TextField(
                      controller: passCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'كلمة المرور (6 أحرف فأكثر) *'),
                    ),
                  ],
                ],
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) return;
                    final state = context.read<AppState>();
                    await state.repo.createOrFindParent(
                      actor: state.currentUser!,
                      fullName: nameCtrl.text,
                      phone: phoneCtrl.text,
                      notes: notesCtrl.text,
                      createUserAccount: createLogin,
                      username: userCtrl.text.isEmpty ? null : userCtrl.text,
                      password: passCtrl.text.isEmpty ? null : passCtrl.text,
                    );
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  },
                  child: const Text('حفظ بيانات ولي الأمر'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إدارة أولياء الأمور')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addParent,
        icon: const Icon(Icons.person_add_alt),
        label: const Text('ولي أمر جديد'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _parents.isEmpty
              ? const EmptyStateWidget(
                  icon: Icons.family_restroom_outlined,
                  title: 'لا يوجد أولياء أمور مسجلين',
                  subtitle: 'يتم ربط ولي الأمر تلقائيًا عند إضافة طالب طفل، أو يمكنك إضافته يدويًا هنا.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: _parents.length,
                  itemBuilder: (ctx, i) {
                    final p = _parents[i];
                    final kids = _childrenByParent[p.id] ?? [];
                    return Card(
                      child: ExpansionTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppTheme.accentGoldSoft,
                          child: Icon(Icons.family_restroom_rounded, color: AppTheme.primaryGreen),
                        ),
                        title: Text(p.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${p.phone} • الأبناء: ${kids.length}'),
                        children: [
                          ...kids.map((k) => ListTile(
                                dense: true,
                                title: Text(k.fullName),
                                subtitle: Text('المحفوظ: ${k.memorizedAyahsCount} آية'),
                                trailing: const Icon(Icons.chevron_left),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => StudentDetailScreen(studentId: k.id),
                                  ),
                                ),
                              )),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                            child: OutlinedButton.icon(
                              onPressed: () {
                                final summary = kids
                                    .map((k) => '• ${k.fullName}: ${k.memorizedAyahsCount} آية محفوظة')
                                    .join('\n');
                                WhatsAppService.openWhatsAppChat(
                                  rawPhone: p.phone,
                                  message: 'السلام عليكم ورحمة الله وبركاته ${p.fullName}\nملخص متابعة الأبناء:\n$summary',
                                );
                              },
                              icon: const Icon(Icons.chat_outlined),
                              label: const Text('إرسال ملخص متابعة عبر واتساب'),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
