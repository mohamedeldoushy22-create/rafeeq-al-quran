import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../groups/group_detail_screen.dart';

enum CalendarViewMode { daily, weekly, monthly }

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  CalendarViewMode _mode = CalendarViewMode.daily;
  DateTime _focusedDate = AppDateUtils.nowCairo();
  List<QuranSession> _sessions = [];
  Map<String, String> _groupNames = {};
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

  (String, String) _currentRange() {
    if (_mode == CalendarViewMode.daily) {
      final iso = AppDateUtils.isoDate(_focusedDate);
      return (iso, iso);
    } else if (_mode == CalendarViewMode.weekly) {
      // Start week on Saturday (weekday 6)
      final diff = (_focusedDate.weekday - 6 + 7) % 7;
      final start = _focusedDate.subtract(Duration(days: diff));
      final end = start.add(const Duration(days: 6));
      return (AppDateUtils.isoDate(start), AppDateUtils.isoDate(end));
    } else {
      final start = DateTime(_focusedDate.year, _focusedDate.month, 1);
      final end = DateTime(_focusedDate.year, _focusedDate.month + 1, 0);
      return (AppDateUtils.isoDate(start), AppDateUtils.isoDate(end));
    }
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final user = state.currentUser;
    if (user == null) return;
    setState(() => _loading = true);
    final groups = await state.repo.getGroups(actor: user, actorTeacherId: state.actorTeacherId);
    for (final g in groups) {
      await state.repo.ensureRecurringSessions(group: g, actor: user, daysAhead: 35);
    }
    final (start, end) = _currentRange();
    final sessions = await state.repo.getSessionsInRange(
      actor: user,
      actorTeacherId: state.actorTeacherId,
      startDate: start,
      endDate: end,
    );
    if (mounted) {
      setState(() {
        _groupNames = {for (final g in groups) g.id: g.name};
        _sessions = sessions;
        _loading = false;
      });
    }
  }

  void _stepDate(int delta) {
    setState(() {
      if (_mode == CalendarViewMode.daily) {
        _focusedDate = _focusedDate.add(Duration(days: delta));
      } else if (_mode == CalendarViewMode.weekly) {
        _focusedDate = _focusedDate.add(Duration(days: delta * 7));
      } else {
        _focusedDate = DateTime(_focusedDate.year, _focusedDate.month + delta, 1);
      }
    });
    _load();
  }

  Future<void> _addExceptionalSession() async {
    final state = context.read<AppState>();
    final groups = await state.repo.getGroups(
      actor: state.currentUser!,
      actorTeacherId: state.actorTeacherId,
    );
    if (groups.isEmpty) {
      if (mounted) showAppSnack(context, 'لا توجد حلقات لإضافة حصة استثنائية.', isError: true);
      return;
    }
    QuranGroup selectedGroup = groups.first;
    DateTime pickedDate = _focusedDate;
    final startCtrl = TextEditingController(text: selectedGroup.startTime);
    final endCtrl = TextEditingController(text: selectedGroup.endTime);
    final linkCtrl = TextEditingController(text: selectedGroup.meetingLink ?? '');

    if (!mounted) return;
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
                const Text('إضافة حصة استثنائية', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedGroup.id,
                  decoration: const InputDecoration(labelText: 'الحلقة'),
                  items: groups.map((g) => DropdownMenuItem(value: g.id, child: Text(g.name))).toList(),
                  onChanged: (id) {
                    final g = groups.firstWhere((x) => x.id == id);
                    setModal(() {
                      selectedGroup = g;
                      startCtrl.text = g.startTime;
                      endCtrl.text = g.endTime;
                      linkCtrl.text = g.meetingLink ?? '';
                    });
                  },
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final p = await showDatePicker(
                      context: ctx,
                      initialDate: pickedDate,
                      firstDate: DateTime.now().subtract(const Duration(days: 30)),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (p != null) setModal(() => pickedDate = p);
                  },
                  icon: const Icon(Icons.event),
                  label: Text('التاريخ: ${AppDateUtils.isoDate(pickedDate)}'),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: startCtrl,
                      decoration: const InputDecoration(labelText: 'البداية (HH:mm)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: endCtrl,
                      decoration: const InputDecoration(labelText: 'النهاية (HH:mm)'),
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                TextField(
                  controller: linkCtrl,
                  decoration: const InputDecoration(labelText: 'رابط الاجتماع الإلكتروني'),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    final iso = AppDateUtils.isoDate(pickedDate);
                    final conflicts = await state.repo.detectSessionConflicts(
                      teacherId: selectedGroup.teacherId,
                      sessionDate: iso,
                      startTime: startCtrl.text,
                      endTime: endCtrl.text,
                    );
                    if (conflicts.isNotEmpty && ctx.mounted) {
                      final go = await confirmDialog(
                        ctx,
                        title: 'تعارض مواعيد المحفظ!',
                        message:
                            'يوجد تعارض مع "${conflicts.first.conflictingGroupName}" في نفس الوقت (${conflicts.first.startTime}-${conflicts.first.endTime}). هل تريد المتابعة؟',
                        isDanger: true,
                      );
                      if (!go) return;
                    }
                    await state.repo.createExceptionalSession(
                      actor: state.currentUser!,
                      actorTeacherId: state.actorTeacherId,
                      group: selectedGroup,
                      sessionDate: iso,
                      startTime: startCtrl.text,
                      endTime: endCtrl.text,
                      meetingLink: linkCtrl.text,
                    );
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  },
                  child: const Text('حفظ الحصة الاستثنائية'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true && mounted) {
      context.read<AppState>().notifyDataChanged();
      await _load();
    }
  }

  Future<void> _manageSession(QuranSession s) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.play_arrow_rounded, color: AppTheme.primaryGreen),
              title: const Text('فتح الحلقة وتسجيل الحضور'),
              onTap: () => Navigator.pop(ctx, 'open'),
            ),
            if (s.meetingLink?.isNotEmpty ?? false)
              ListTile(
                leading: const Icon(Icons.videocam_rounded, color: AppTheme.info),
                title: const Text('فتح رابط الاجتماع (Meet / Zoom)'),
                onTap: () => Navigator.pop(ctx, 'meet'),
              ),
            ListTile(
              leading: const Icon(Icons.edit_calendar_rounded, color: AppTheme.accentGold),
              title: const Text('تغيير موعد هذه الحصة فقط'),
              onTap: () => Navigator.pop(ctx, 'reschedule'),
            ),
            ListTile(
              leading: const Icon(Icons.schedule_send_rounded, color: AppTheme.warning),
              title: const Text('تأجيل الحصة'),
              onTap: () => Navigator.pop(ctx, 'postpone'),
            ),
            ListTile(
              leading: const Icon(Icons.cancel_outlined, color: AppTheme.danger),
              title: const Text('إلغاء الحصة'),
              onTap: () => Navigator.pop(ctx, 'cancel'),
            ),
          ],
        ),
      ),
    );

    if (action == null || !mounted) return;
    final state = context.read<AppState>();

    if (action == 'open') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => GroupDetailScreen(groupId: s.groupId, initialSessionId: s.id),
        ),
      ).then((_) => _load());
    } else if (action == 'meet') {
      final uri = Uri.tryParse(s.meetingLink!);
      if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (action == 'postpone' || action == 'cancel') {
      await state.repo.updateSession(
        actor: state.currentUser!,
        actorTeacherId: state.actorTeacherId,
        session: QuranSession(
          id: s.id,
          groupId: s.groupId,
          teacherId: s.teacherId,
          title: s.title,
          sessionDate: s.sessionDate,
          startTime: s.startTime,
          endTime: s.endTime,
          durationMinutes: s.durationMinutes,
          timezone: s.timezone,
          isExceptional: s.isExceptional,
          isRescheduled: s.isRescheduled,
          status: action == 'postpone' ? AppConstants.sessionPostponed : AppConstants.sessionCancelled,
          meetingLink: s.meetingLink,
          notes: s.notes,
          createdBy: s.createdBy,
          createdAt: s.createdAt,
          updatedAt: s.updatedAt,
        ),
      );
      state.notifyDataChanged();
      await _load();
    } else if (action == 'reschedule') {
      DateTime newDate = DateTime.tryParse(s.sessionDate) ?? AppDateUtils.nowCairo();
      final stCtrl = TextEditingController(text: s.startTime);
      final etCtrl = TextEditingController(text: s.endTime);
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setD) => AlertDialog(
            title: const Text('تغيير موعد الحصة فقط'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final p = await showDatePicker(
                      context: ctx,
                      initialDate: newDate,
                      firstDate: DateTime.now().subtract(const Duration(days: 7)),
                      lastDate: DateTime.now().add(const Duration(days: 180)),
                    );
                    if (p != null) setD(() => newDate = p);
                  },
                  icon: const Icon(Icons.event),
                  label: Text(AppDateUtils.isoDate(newDate)),
                ),
                const SizedBox(height: 8),
                TextField(controller: stCtrl, decoration: const InputDecoration(labelText: 'البداية (HH:mm)')),
                const SizedBox(height: 8),
                TextField(controller: etCtrl, decoration: const InputDecoration(labelText: 'النهاية (HH:mm)')),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
              ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
            ],
          ),
        ),
      );
      if (ok == true && mounted) {
        final newIso = AppDateUtils.isoDate(newDate);
        await state.repo.updateSession(
          actor: state.currentUser!,
          actorTeacherId: state.actorTeacherId,
          session: QuranSession(
            id: s.id,
            groupId: s.groupId,
            teacherId: s.teacherId,
            title: s.title,
            sessionDate: newIso,
            startTime: stCtrl.text,
            endTime: etCtrl.text,
            durationMinutes: s.durationMinutes,
            timezone: s.timezone,
            isExceptional: s.isExceptional,
            isRescheduled: true,
            status: AppConstants.sessionScheduled,
            meetingLink: s.meetingLink,
            notes: s.notes,
            createdBy: s.createdBy,
            createdAt: s.createdAt,
            updatedAt: s.updatedAt,
          ),
        );
        state.notifyDataChanged();
        await _load();
        if (mounted) showAppSnack(context, 'تم تعديل موعد هذه الحصة دون تغيير الجدول الأساسي');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final (start, end) = _currentRange();
    final headerText = _mode == CalendarViewMode.daily
        ? AppDateUtils.formatArabicDateWithDay(_focusedDate)
        : (_mode == CalendarViewMode.weekly
            ? 'من ${AppDateUtils.formatArabicDate(start)} إلى ${AppDateUtils.formatArabicDate(end)}'
            : '${AppConstants.monthName(_focusedDate.month)} ${_focusedDate.year}');

    return Scaffold(
      appBar: AppBar(title: const Text('التقويم والمواعيد')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addExceptionalSession,
        icon: const Icon(Icons.add_alarm_rounded),
        label: const Text('حصة استثنائية'),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                SegmentedButton<CalendarViewMode>(
                  segments: const [
                    ButtonSegment(value: CalendarViewMode.daily, label: Text('يومي')),
                    ButtonSegment(value: CalendarViewMode.weekly, label: Text('أسبوعي')),
                    ButtonSegment(value: CalendarViewMode.monthly, label: Text('شهري')),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) {
                    setState(() => _mode = s.first);
                    _load();
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(onPressed: () => _stepDate(-1), icon: const Icon(Icons.chevron_right)),
                    Expanded(
                      child: Column(
                        children: [
                          Text(headerText,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                          Text(AppDateUtils.currentCairoOffsetLabel(),
                              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                        ],
                      ),
                    ),
                    IconButton(onPressed: () => _stepDate(1), icon: const Icon(Icons.chevron_left)),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _sessions.isEmpty
                    ? const EmptyStateWidget(
                        icon: Icons.event_busy_outlined,
                        title: 'لا توجد حصص في هذه الفترة',
                        subtitle: 'يمكنك إضافة حصة استثنائية أو ضبط أيام انعقاد الحلقات.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(14),
                        itemCount: _sessions.length,
                        itemBuilder: (ctx, i) {
                          final s = _sessions[i];
                          final color = s.status == 'completed'
                              ? AppTheme.success
                              : (s.status == 'cancelled'
                                  ? AppTheme.danger
                                  : (s.status == 'postponed' ? AppTheme.warning : AppTheme.primaryGreen));
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: color.withValues(alpha: 0.12),
                                child: Icon(
                                  s.isExceptional ? Icons.star_rounded : Icons.event_rounded,
                                  color: color,
                                ),
                              ),
                              title: Text(
                                s.title.isNotEmpty ? s.title : (_groupNames[s.groupId] ?? 'حلقة'),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                '${AppDateUtils.formatArabicDate(s.sessionDate)} • '
                                '${AppDateUtils.formatTimeArabic(s.startTime)} - ${AppDateUtils.formatTimeArabic(s.endTime)}'
                                '${s.isExceptional ? " • استثنائية" : ""}'
                                '${s.isRescheduled ? " • معدّلة" : ""}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: StatusBadge(
                                label: AppConstants.sessionStatusLabel(s.status),
                                color: color,
                              ),
                              onTap: () => _manageSession(s),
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
