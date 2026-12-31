import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../core/utils/date_utils.dart';

/// Local-only notification service (zero paid push services required).
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    try {
      AppDateUtils.init();
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);
      await _plugin.initialize(initSettings);

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
      _initialized = true;
    } catch (_) {
      // Safe fallback in environments without notification channels (e.g. unit tests)
    }
  }

  static Future<void> showNow({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'rafeeq_alerts',
          'تنبيهات رفيق القرآن',
          channelDescription: 'تنبيهات المواعيد والحضور والواجبات والمراجعة والتقارير',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _plugin.show(id, title, body, details);
    } catch (_) {}
  }

  static Future<void> scheduleSessionReminder({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledCairoTime,
  }) async {
    if (!_initialized) return;
    try {
      if (scheduledCairoTime.isBefore(AppDateUtils.nowCairo())) return;
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'rafeeq_sessions',
          'تذكير الحلقات',
          channelDescription: 'تذكير بقرب موعد حلقات تحفيظ القرآن الكريم',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduledCairoTime,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {}
  }

  static Future<void> cancel(int id) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id);
    } catch (_) {}
  }

  static Future<void> cancelAll() async {
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
