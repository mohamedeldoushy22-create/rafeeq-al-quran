import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/data/quran_data.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../services/quran_progress_service.dart';

/// Interactive visual map of all 114 Surahs and 30 Juz directly computed
/// from real MemorizationRecords & RevisionRecords.
class QuranMapScreen extends StatefulWidget {
  final Student student;
  const QuranMapScreen({super.key, required this.student});

  @override
  State<QuranMapScreen> createState() => _QuranMapScreenState();
}

class _QuranMapScreenState extends State<QuranMapScreen> {
  QuranAchievementSummary? _summary;
  bool _loading = true;
  bool _showJuzView = false;
  String? _statusFilter;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    setState(() => _loading = true);
    final summary = await state.repo.getStudentQuranProgress(
      actor: state.currentUser!,
      actorTeacherId: state.actorTeacherId,
      studentId: widget.student.id,
    );
    if (mounted) {
      setState(() {
        _summary = summary;
        _loading = false;
      });
    }
  }

  void _showSurahDetails(SurahProgress sp) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.62,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (ctx, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.masteryColor(sp.status),
                  child: Text('${sp.surah.number}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('سورة ${sp.surah.name}',
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                      Text(
                        '${sp.surah.revelationLabel} • ${sp.surah.ayahCount} آية • تبدأ في الجزء ${sp.surah.startJuz}',
                        style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: sp.completionRatio,
              minHeight: 10,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: Colors.grey.shade200,
              color: AppTheme.masteryColor(sp.status),
            ),
            const SizedBox(height: 8),
            Text(
              'الحالة: ${AppConstants.masteryLabel(sp.status)} • '
              'المحفوظ فعليًا: ${sp.memorizedCount} من ${sp.surah.ayahCount} آية '
              '(${(sp.completionRatio * 100).toStringAsFixed(0)}%) • آخر آية: ${sp.lastAyahReached}',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const Divider(height: 24),
            const Text('سجل التسميع والحفظ في السورة',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 6),
            if (sp.memRecords.isEmpty)
              const Text('لم يُسجَّل حفظ لهذه السورة بعد.', style: TextStyle(color: AppTheme.textSecondary))
            else
              ...sp.memRecords.map((m) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.menu_book_rounded, color: AppTheme.primaryGreen, size: 20),
                    title: Text('الآيات من ${m.ayahFrom} إلى ${m.ayahTo} (${m.ayahCount} آية)'),
                    subtitle: Text(
                      '${AppDateUtils.formatArabicDate(m.recordDate)} • الدرجة ${m.score}/10 • ${AppConstants.masteryLabel(m.masteryLevel)}',
                    ),
                  )),
            const Divider(height: 24),
            const Text('سجل المراجعة في السورة',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 6),
            if (sp.revRecords.isEmpty)
              const Text('لم تُسجَّل مراجعة لهذه السورة بعد.', style: TextStyle(color: AppTheme.textSecondary))
            else
              ...sp.revRecords.map((r) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.repeat_rounded,
                      color: r.needsIntensiveReview ? AppTheme.danger : AppTheme.info,
                      size: 20,
                    ),
                    title: Text('الآيات من ${r.ayahFrom} إلى ${r.ayahTo}'),
                    subtitle: Text(
                      '${AppDateUtils.formatArabicDate(r.recordDate)} • الدرجة ${r.score}/10'
                      '${r.weakPoints?.isNotEmpty == true ? " • ضعف: ${r.weakPoints}" : ""}',
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('خريطة القرآن - ${widget.student.fullName}'),
        actions: [
          IconButton(
            tooltip: _showJuzView ? 'عرض السور الـ114' : 'عرض الأجزاء الـ30',
            icon: Icon(_showJuzView ? Icons.grid_view_rounded : Icons.view_module_rounded),
            onPressed: () => setState(() => _showJuzView = !_showJuzView),
          ),
        ],
      ),
      body: _loading || _summary == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Summary header
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'الإنجاز الكلي: ${_summary!.overallCompletionPercent.toStringAsFixed(1)}%',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                          Text(
                            '${_summary!.totalMemorizedAyahs} / ${QuranData.totalAyahs} آية • ${_summary!.completedJuzCount} جزء',
                            style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: _summary!.overallCompletionPercent / 100.0,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(6),
                        backgroundColor: Colors.grey.shade200,
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(height: 10),
                      // Interactive color legend filter chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _legendChip(null, 'الكل (114)', AppTheme.primaryGreen),
                            _legendChip(AppConstants.masteryMastered,
                                'متقن (${_summary!.completedSurahsCount})', AppTheme.mapMastered),
                            _legendChip(AppConstants.masteryNeedsConsolidation,
                                'تثبيت (${_summary!.consolidationSurahsCount})', AppTheme.mapConsolidation),
                            _legendChip(AppConstants.masteryInProgress,
                                'جارٍ (${_summary!.inProgressSurahsCount})', AppTheme.mapInProgress),
                            _legendChip(AppConstants.masteryNeedsReview,
                                'مراجعة مكثفة (${_summary!.needsReviewSurahsCount})', AppTheme.mapNeedsReview),
                            _legendChip(AppConstants.masteryNotStarted,
                                'لم يبدأ (${_summary!.notStartedSurahsCount})', AppTheme.mapNotStarted),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: _showJuzView ? _buildJuzGrid() : _buildSurahGrid(),
                ),
              ],
            ),
    );
  }

  Widget _legendChip(String? status, String label, Color color) {
    final active = _statusFilter == status;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() => _statusFilter = active ? null : status),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: active ? color : color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: active ? Colors.white : color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSurahGrid() {
    final filtered = _statusFilter == null
        ? _summary!.surahProgressList
        : _summary!.surahProgressList.where((s) => s.status == _statusFilter).toList();

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.08,
      ),
      itemCount: filtered.length,
      itemBuilder: (ctx, i) {
        final sp = filtered[i];
        final color = AppTheme.masteryColor(sp.status);
        return InkWell(
          onTap: () => _showSurahDetails(sp),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color, width: 1.3),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${sp.surah.number}. ${sp.surah.name}',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${sp.memorizedCount}/${sp.surah.ayahCount} آية',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
                ),
                if (sp.lastAyahReached > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    'آخر آية: ${sp.lastAyahReached}',
                    style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                  ),
                ],
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: sp.completionRatio,
                    minHeight: 5,
                    backgroundColor: Colors.white70,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildJuzGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.05,
      ),
      itemCount: _summary!.juzProgressList.length,
      itemBuilder: (ctx, i) {
        final jp = _summary!.juzProgressList[i];
        final color = jp.needsReview
            ? AppTheme.mapNeedsReview
            : (jp.isCompleted
                ? AppTheme.mapMastered
                : (jp.memorizedAyahs > 0 ? AppTheme.mapInProgress : AppTheme.mapNotStarted));
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color, width: 1.3),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('الجزء ${jp.juzNumber}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 4),
              Text('${(jp.completionRatio * 100).toStringAsFixed(0)}%',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: color)),
              Text('${jp.memorizedAyahs}/${jp.totalAyahs} آية',
                  style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary)),
            ],
          ),
        );
      },
    );
  }
}
