import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../services/report_service.dart';
import '../../widgets/common_widgets.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  List<Map<String, dynamic>> _trend = [];
  List<Map<String, dynamic>> _teacherStats = [];
  List<Student> _students = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final user = state.currentUser!;
    setState(() => _loading = true);
    final trend = await state.repo.getMonthlyTrendStats(
      actor: user,
      actorTeacherId: state.actorTeacherId,
      monthsBack: 6,
    );
    final students = await state.repo.getStudents(
      actor: user,
      actorTeacherId: state.actorTeacherId,
    );
    final tStats = user.isAdmin ? await state.repo.getTeacherPerformanceStats(user) : <Map<String, dynamic>>[];

    if (mounted) {
      setState(() {
        _trend = trend;
        _teacherStats = tStats;
        _students = students;
        _loading = false;
      });
    }
  }

  Future<void> _exportPdf() async {
    final user = context.read<AppState>().currentUser!;
    final headers = user.isAdmin
        ? ['المحفظ', 'الحلقات', 'الطلاب', 'آيات الحفظ', 'الحضور', 'الواجبات المكتملة']
        : ['الطالب', 'الفئة', 'آيات الحفظ', 'مستوى الحفظ', 'مستوى التجويد'];

    final rows = user.isAdmin
        ? _teacherStats
            .map((t) => [
                  '${t['full_name']}',
                  '${t['groups_count']}',
                  '${t['students_count']}',
                  '${t['total_mem_ayahs']}',
                  '${t['present_count']}/${t['total_attendance']}',
                  '${t['completed_assignments']}',
                ])
            .toList()
        : _students
            .map((s) => [
                  s.fullName,
                  s.studentType == 'child' ? 'طفل' : 'بالغ',
                  '${s.memorizedAyahsCount}',
                  s.memorizationLevel,
                  s.tajweedLevel,
                ])
            .toList();

    final bytes = await ReportService.buildSummaryReportPdf(
      title: user.isAdmin ? 'تقرير أداء المحفظين - رفيق القرآن' : 'تقرير طلاب المحفظ - رفيق القرآن',
      headers: headers,
      rows: rows,
    );
    await ReportService.previewAndPrintPdf(bytes: bytes, filename: 'rafeeq_report.pdf');
  }

  Future<void> _exportExcel() async {
    final user = context.read<AppState>().currentUser!;
    final headers = user.isAdmin
        ? ['المحفظ', 'الحلقات', 'الطلاب', 'آيات الحفظ', 'الحضور', 'الواجبات المكتملة']
        : ['الطالب', 'الفئة', 'آيات الحفظ', 'مستوى الحفظ', 'مستوى التجويد'];

    final rows = user.isAdmin
        ? _teacherStats
            .map((t) => [
                  '${t['full_name']}',
                  t['groups_count'],
                  t['students_count'],
                  t['total_mem_ayahs'],
                  '${t['present_count']}/${t['total_attendance']}',
                  t['completed_assignments'],
                ])
            .toList()
        : _students
            .map((s) => [
                  s.fullName,
                  s.studentType == 'child' ? 'طفل' : 'بالغ',
                  s.memorizedAyahsCount,
                  s.memorizationLevel,
                  s.tajweedLevel,
                ])
            .toList();

    final file = await ReportService.exportExcelReport(
      filename: 'rafeeq_report.xlsx',
      sheetName: 'التقرير',
      headers: headers,
      rows: rows,
    );
    await ReportService.shareExcelFile(file);
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AppState>().currentUser!.isAdmin;
    return Scaffold(
      appBar: AppBar(
        title: const Text('التقارير والإحصائيات'),
        actions: [
          IconButton(tooltip: 'تصدير PDF', icon: const Icon(Icons.picture_as_pdf_rounded), onPressed: _exportPdf),
          IconButton(tooltip: 'تصدير Excel', icon: const Icon(Icons.table_chart_rounded), onPressed: _exportExcel),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _exportPdf,
                        icon: const Icon(Icons.picture_as_pdf_rounded),
                        label: const Text('تصدير PDF'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _exportExcel,
                        icon: const Icon(Icons.table_chart_rounded),
                        label: const Text('تصدير Excel'),
                      ),
                    ),
                  ],
                ),
                const SectionHeader(title: 'مقارنة الحفظ والمراجعة خلال آخر 6 أشهر'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      height: 220,
                      child: BarChart(
                        BarChartData(
                          borderData: FlBorderData(show: false),
                          gridData: const FlGridData(show: true, drawVerticalLine: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (val, _) {
                                  final idx = val.toInt();
                                  if (idx < 0 || idx >= _trend.length) return const SizedBox.shrink();
                                  return Text('${_trend[idx]['label']}', style: const TextStyle(fontSize: 10));
                                },
                              ),
                            ),
                          ),
                          barGroups: List.generate(_trend.length, (i) {
                            final mem = (_trend[i]['mem_ayahs'] as int).toDouble();
                            final rev = (_trend[i]['rev_ayahs'] as int).toDouble();
                            return BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(toY: mem, color: AppTheme.primaryGreen, width: 10),
                                BarChartRodData(toY: rev, color: AppTheme.accentGold, width: 10),
                              ],
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
                ),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.square, size: 12, color: AppTheme.primaryGreen),
                    SizedBox(width: 4),
                    Text('حفظ جديد', style: TextStyle(fontSize: 12)),
                    SizedBox(width: 16),
                    Icon(Icons.square, size: 12, color: AppTheme.accentGold),
                    SizedBox(width: 4),
                    Text('مراجعة', style: TextStyle(fontSize: 12)),
                  ],
                ),
                if (isAdmin) ...[
                  const SectionHeader(title: 'أداء المحفظين'),
                  ..._teacherStats.map((t) {
                    final totalAtt = t['total_attendance'] as int;
                    final present = t['present_count'] as int;
                    final rate = totalAtt == 0 ? 0.0 : (present / totalAtt) * 100;
                    return Card(
                      child: ListTile(
                        title: Text('${t['full_name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          'حلقات: ${t['groups_count']} • طلاب: ${t['students_count']} • حفظ: ${t['total_mem_ayahs']} آية\n'
                          'نسبة الحضور: ${rate.toStringAsFixed(0)}% • واجبات مكتملة: ${t['completed_assignments']}',
                        ),
                        isThreeLine: true,
                      ),
                    );
                  }),
                ] else ...[
                  const SectionHeader(title: 'تقدم طلابي'),
                  ..._students.map((s) => Card(
                        child: ListTile(
                          title: Text(s.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('المحفوظ: ${s.memorizedAyahsCount} آية • ${s.memorizationLevel}'),
                        ),
                      )),
                ],
              ],
            ),
    );
  }
}
