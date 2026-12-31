import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../constants/app_constants.dart';

/// Date and time utilities centered around Egypt timezone (Africa/Cairo)
/// with automatic Daylight Saving Time (DST) handling via IANA tzdata.
class AppDateUtils {
  AppDateUtils._();

  static bool _initialized = false;
  static late tz.Location _cairo;

  static void init() {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    _cairo = tz.getLocation(AppConstants.defaultTimezone);
    _initialized = true;
  }

  static tz.Location get cairoLocation {
    if (!_initialized) init();
    return _cairo;
  }

  static tz.TZDateTime nowCairo() {
    if (!_initialized) init();
    return tz.TZDateTime.now(_cairo);
  }

  static tz.TZDateTime toCairo(DateTime dt) {
    if (!_initialized) init();
    return tz.TZDateTime.from(dt.toUtc(), _cairo);
  }

  static String isoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String todayIso() => isoDate(nowCairo());

  static String nowIsoUtc() => DateTime.now().toUtc().toIso8601String();

  static String formatArabicDate(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    return '${parsed.day} ${AppConstants.monthName(parsed.month)} ${parsed.year}';
  }

  static String formatArabicDateWithDay(DateTime dt) {
    return '${AppConstants.dayName(dt.weekday)}، ${dt.day} ${AppConstants.monthName(dt.month)} ${dt.year}';
  }

  static String formatTimeArabic(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return hhmm;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    final period = h >= 12 ? 'م' : 'ص';
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$h12:${m.toString().padLeft(2, '0')} $period';
  }

  static int timeToMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return 0;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return h * 60 + m;
  }

  static String minutesToTime(int totalMinutes) {
    final clamped = ((totalMinutes % 1440) + 1440) % 1440;
    final h = (clamped ~/ 60).toString().padLeft(2, '0');
    final m = (clamped % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  static bool rangesOverlap(String startA, String endA, String startB, String endB) {
    final a1 = timeToMinutes(startA);
    final a2 = timeToMinutes(endA);
    final b1 = timeToMinutes(startB);
    final b2 = timeToMinutes(endB);
    return a1 < b2 && b1 < a2;
  }

  static String currentCairoOffsetLabel() {
    final now = nowCairo();
    final offsetHours = now.timeZoneOffset.inHours;
    final isDst = now.timeZone.isDst;
    return 'توقيت القاهرة (UTC+$offsetHours${isDst ? " - صيفي" : " - شتوي"})';
  }

  static tz.TZDateTime buildCairoDateTime(String isoDateStr, String hhmm) {
    final date = DateTime.tryParse(isoDateStr) ?? nowCairo();
    final parts = hhmm.split(':');
    final h = int.tryParse(parts.isNotEmpty ? parts[0] : '0') ?? 0;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    return tz.TZDateTime(cairoLocation, date.year, date.month, date.day, h, m);
  }
}
