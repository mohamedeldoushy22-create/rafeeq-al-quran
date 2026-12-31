import 'dart:io';
import 'dart:typed_data';
import 'package:excel/excel.dart' as xl;
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../core/constants/app_constants.dart';
import '../models/models.dart';

/// Generates authentic Arabic RTL PDFs (using bundled offline Cairo TTF fonts)
/// and Excel (.xlsx) reports with zero paid services required.
class ReportService {
  ReportService._();

  static pw.Font? _regularFont;
  static pw.Font? _boldFont;

  static Future<(pw.Font, pw.Font)> _loadFonts() async {
    if (_regularFont != null && _boldFont != null) {
      return (_regularFont!, _boldFont!);
    }
    final regData = await rootBundle.load('assets/fonts/Cairo-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/Cairo-Bold.ttf');
    _regularFont = pw.Font.ttf(regData);
    _boldFont = pw.Font.ttf(boldData);
    return (_regularFont!, _boldFont!);
  }

  static Future<Uint8List> buildStudentMonthlyReportPdf({
    required MonthlyReport report,
    required Student student,
    required String teacherName,
    required String groupName,
  }) async {
    final (regular, bold) = await _loadFonts();
    final pdf = pw.Document();

    final primary = PdfColor.fromHex('#0F4C3A');
    final gold = PdfColor.fromHex('#C59B43');
    final lightBg = PdfColor.fromHex('#F4F7F5');
    final border = PdfColor.fromHex('#D6E0DB');

    final monthLabel = '${AppConstants.monthName(report.reportMonth)} ${report.reportYear}';

    pw.Widget infoCell(String label, String value) => pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              color: lightBg,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: border, width: 0.7),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(label, style: pw.TextStyle(font: regular, fontSize: 9, color: PdfColors.grey700)),
                pw.SizedBox(height: 2),
                pw.Text(value, style: pw.TextStyle(font: bold, fontSize: 11, color: primary)),
              ],
            ),
          ),
        );

    pw.Widget sectionBox(String title, String body) => pw.Container(
          width: double.infinity,
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: border, width: 0.8),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(title, style: pw.TextStyle(font: bold, fontSize: 11.5, color: primary)),
              pw.SizedBox(height: 4),
              pw.Text(body.isEmpty ? 'لا يوجد' : body,
                  style: pw.TextStyle(font: regular, fontSize: 10, color: PdfColors.grey900)),
            ],
          ),
        );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          // Header banner
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: pw.BoxDecoration(
              color: primary,
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('رفيق القرآن', style: pw.TextStyle(font: bold, fontSize: 18, color: PdfColors.white)),
                    pw.SizedBox(height: 2),
                    pw.Text('التقرير الشهري لمتابعة الطالب',
                        style: pw.TextStyle(font: regular, fontSize: 11, color: gold)),
                  ],
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: pw.BoxDecoration(
                    color: gold,
                    borderRadius: pw.BorderRadius.circular(20),
                  ),
                  child: pw.Text(monthLabel,
                      style: pw.TextStyle(font: bold, fontSize: 10.5, color: primary)),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          // Student metadata
          pw.Row(children: [
            infoCell('اسم الطالب', student.fullName),
            pw.SizedBox(width: 8),
            infoCell('اسم المحفظ', teacherName),
            pw.SizedBox(width: 8),
            infoCell('الحلقة', groupName),
          ]),
          pw.SizedBox(height: 10),

          // Attendance & commitment
          pw.Row(children: [
            infoCell('إجمالي الحصص', '${report.totalSessions}'),
            pw.SizedBox(width: 8),
            infoCell('حضور / تأخير', '${report.presentCount} / ${report.lateCount}'),
            pw.SizedBox(width: 8),
            infoCell('غياب بعذر / بدون', '${report.absentExcusedCount} / ${report.absentUnexcusedCount}'),
            pw.SizedBox(width: 8),
            infoCell('نسبة الالتزام', '${report.commitmentRate.toStringAsFixed(1)}%'),
          ]),
          pw.SizedBox(height: 10),

          // Memorization & evaluation
          pw.Row(children: [
            infoCell('الحفظ الجديد (آيات)', '${report.newMemAyahs} آية'),
            pw.SizedBox(width: 8),
            infoCell('المراجعة (آيات)', '${report.revisionAyahs} آية'),
            pw.SizedBox(width: 8),
            infoCell('متوسط التقييم', '${report.avgEvaluation.toStringAsFixed(1)} / 5'),
            pw.SizedBox(width: 8),
            infoCell('الواجبات (مكتمل/متأخر)', '${report.completedAssignments} / ${report.lateAssignments}'),
          ]),

          sectionBox('مستوى التجويد الحالي', report.tajweedLevel),
          sectionBox('السور والآيات التي تم إنجازها خلال الشهر', report.surahsSummary),
          sectionBox('نقاط القوة', report.strengths),
          sectionBox('الجوانب التي تحتاج إلى تحسين', report.improvements),
          sectionBox('توصيات المحفظ للشهر القادم', report.recommendations),

          pw.SizedBox(height: 20),
          pw.Divider(color: border),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('صدر عن تطبيق رفيق القرآن لإدارة حلقات التحفيظ',
                  style: pw.TextStyle(font: regular, fontSize: 8.5, color: PdfColors.grey600)),
              pw.Text('تاريخ الإصدار: ${report.generatedAt.split('T').first}',
                  style: pw.TextStyle(font: regular, fontSize: 8.5, color: PdfColors.grey600)),
            ],
          ),
        ],
      ),
    );
    return pdf.save();
  }

  static Future<void> previewAndPrintPdf({
    required Uint8List bytes,
    required String filename,
  }) async {
    await Printing.layoutPdf(
      name: filename,
      onLayout: (format) async => bytes,
    );
  }

  static Future<void> sharePdfFile({
    required Uint8List bytes,
    required String filename,
    String? caption,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(file.path)], text: caption ?? 'التقرير الشهري من تطبيق رفيق القرآن');
  }

  static Future<Uint8List> buildSummaryReportPdf({
    required String title,
    required List<String> headers,
    required List<List<String>> rows,
  }) async {
    final (regular, bold) = await _loadFonts();
    final pdf = pw.Document();
    final primary = PdfColor.fromHex('#0F4C3A');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        margin: const pw.EdgeInsets.all(20),
        build: (_) => [
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: primary,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Text(title, style: pw.TextStyle(font: bold, fontSize: 16, color: PdfColors.white)),
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: rows,
            headerStyle: pw.TextStyle(font: bold, fontSize: 10, color: PdfColors.white),
            headerDecoration: pw.BoxDecoration(color: primary),
            cellStyle: pw.TextStyle(font: regular, fontSize: 9.5),
            cellAlignment: pw.Alignment.centerRight,
            rowDecoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
            ),
          ),
        ],
      ),
    );
    return pdf.save();
  }

  /// Generates a real Excel (.xlsx) workbook and shares it via Android share sheet.
  static Future<File> exportExcelReport({
    required String filename,
    required String sheetName,
    required List<String> headers,
    required List<List<dynamic>> rows,
  }) async {
    final workbook = xl.Excel.createExcel();
    final sheet = workbook[sheetName];
    workbook.delete('Sheet1');

    sheet.appendRow(headers.map((h) => xl.TextCellValue(h)).toList());
    for (final row in rows) {
      sheet.appendRow(
        row.map((cell) {
          if (cell is int) return xl.IntCellValue(cell);
          if (cell is double) return xl.DoubleCellValue(cell);
          return xl.TextCellValue(cell?.toString() ?? '');
        }).toList(),
      );
    }

    final bytes = workbook.encode();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(bytes ?? [], flush: true);
    return file;
  }

  static Future<void> shareExcelFile(File file, {String? caption}) async {
    await Share.shareXFiles([XFile(file.path)], text: caption ?? 'تقرير Excel من تطبيق رفيق القرآن');
  }
}
