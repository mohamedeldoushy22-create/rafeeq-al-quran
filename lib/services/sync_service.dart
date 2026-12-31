import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import 'security_service.dart';

class SyncResult {
  final bool success;
  final int pushedCount;
  final int failedCount;
  final String message;

  const SyncResult({
    required this.success,
    required this.pushedCount,
    required this.failedCount,
    required this.message,
  });
}

/// Optional free-tier Supabase REST sync client.
/// - Requires ZERO hardcoded secrets in the app binary.
/// - Admin configures Supabase Project URL & Anon Key in Settings only if cloud sync is desired.
/// - Works 100% offline with an outbox queue (`SyncQueue`).
class SyncService {
  SyncService._();

  static const Set<String> _syncableTables = {
    'Users',
    'Teachers',
    'Parents',
    'Students',
    'ParentStudents',
    'ParentContactLogs',
    'Groups',
    'GroupStudents',
    'Sessions',
    'Attendance',
    'MemorizationRecords',
    'RevisionRecords',
    'TajweedAssessments',
    'Assignments',
    'AssignmentSubmissions',
    'MonthlyReports',
    'Notifications',
    'AuditLogs',
    'AppSettings',
  };

  static Future<int> getPendingCount() async {
    final db = await AppDatabase.instance.database;
    final res = await db.rawQuery(
      "SELECT COUNT(*) as c FROM SyncQueue WHERE sync_status IN ('pending','failed')",
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  static Future<SyncResult> testConnection({
    required String url,
    required String anonKey,
  }) async {
    final cleanUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (!cleanUrl.startsWith('https://')) {
      return const SyncResult(
        success: false,
        pushedCount: 0,
        failedCount: 0,
        message: 'يجب أن يبدأ رابط Supabase بـ https:// لحماية البيانات.',
      );
    }
    try {
      final resp = await http
          .get(
            Uri.parse('$cleanUrl/rest/v1/'),
            headers: {
              'apikey': anonKey.trim(),
              'Authorization': 'Bearer ${anonKey.trim()}',
            },
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return const SyncResult(
          success: true,
          pushedCount: 0,
          failedCount: 0,
          message: 'تم التحقق من الاتصال بخادم Supabase بنجاح.',
        );
      }
      return SyncResult(
        success: false,
        pushedCount: 0,
        failedCount: 0,
        message: 'تعذّر الاتصال (رمز الاستجابة: ${resp.statusCode}). تحقق من الرابط والمفتاح.',
      );
    } catch (e) {
      return SyncResult(
        success: false,
        pushedCount: 0,
        failedCount: 0,
        message: 'خطأ في الاتصال بالإنترنت أو الخادم: $e',
      );
    }
  }

  static Future<SyncResult> syncPendingQueue() async {
    final config = await SecurityService.readSupabaseConfig();
    if (config == null) {
      final pending = await getPendingCount();
      return SyncResult(
        success: false,
        pushedCount: 0,
        failedCount: 0,
        message: 'وضع العمل المحلي نشط ($pending عملية بانتظار المزامنة). يمكنك ربط Supabase المجاني من الإعدادات.',
      );
    }

    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'SyncQueue',
      where: "sync_status IN ('pending','failed')",
      orderBy: 'created_at ASC',
      limit: 100,
    );

    if (rows.isEmpty) {
      return const SyncResult(
        success: true,
        pushedCount: 0,
        failedCount: 0,
        message: 'جميع البيانات المحلية متزامنة بالكامل.',
      );
    }

    final baseUrl = config.url.replaceAll(RegExp(r'/+$'), '');
    int pushed = 0;
    int failed = 0;

    for (final row in rows) {
      final queueId = row['id'] as String;
      final entityType = row['entity_type'] as String;
      final entityId = row['entity_id'] as String;
      final operation = row['operation'] as String;
      final payloadJson = row['payload_json'] as String;

      if (!_syncableTables.contains(entityType)) {
        await db.update(
          'SyncQueue',
          {'sync_status': 'synced', 'synced_at': DateTime.now().toUtc().toIso8601String()},
          where: 'id = ?',
          whereArgs: [queueId],
        );
        continue;
      }

      try {
        final tableEndpoint = '$baseUrl/rest/v1/${entityType.toLowerCase()}';
        final headers = {
          'apikey': config.anonKey,
          'Authorization': 'Bearer ${config.anonKey}',
          'Content-Type': 'application/json',
          'Prefer': 'resolution=merge-duplicates',
        };

        http.Response resp;
        if (operation == 'delete') {
          final keyCol = entityType == 'AppSettings' ? 'key' : 'id';
          resp = await http
              .delete(
                Uri.parse('$tableEndpoint?$keyCol=eq.$entityId'),
                headers: headers,
              )
              .timeout(const Duration(seconds: 12));
        } else {
          final payload = jsonDecode(payloadJson);
          resp = await http
              .post(
                Uri.parse(tableEndpoint),
                headers: headers,
                body: jsonEncode(payload),
              )
              .timeout(const Duration(seconds: 12));
        }

        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          await db.update(
            'SyncQueue',
            {
              'sync_status': 'synced',
              'synced_at': DateTime.now().toUtc().toIso8601String(),
              'error_message': null,
            },
            where: 'id = ?',
            whereArgs: [queueId],
          );
          pushed++;
        } else {
          await db.update(
            'SyncQueue',
            {
              'sync_status': 'failed',
              'error_message': 'HTTP ${resp.statusCode}: ${resp.body}',
            },
            where: 'id = ?',
            whereArgs: [queueId],
          );
          failed++;
        }
      } catch (e) {
        await db.update(
          'SyncQueue',
          {'sync_status': 'failed', 'error_message': e.toString()},
          where: 'id = ?',
          whereArgs: [queueId],
        );
        failed++;
      }
    }

    return SyncResult(
      success: failed == 0,
      pushedCount: pushed,
      failedCount: failed,
      message: failed == 0
          ? 'تمت مزامنة $pushed عملية بنجاح.'
          : 'تمت مزامنة $pushed عملية، وفشلت $failed عملية (سيتم إعادة المحاولة عند عودة الاتصال).',
    );
  }
}
