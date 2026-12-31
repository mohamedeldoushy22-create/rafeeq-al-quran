import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/constants/app_constants.dart';
import '../models/models.dart';

class UnauthorizedAccessException implements Exception {
  final String message;
  const UnauthorizedAccessException(this.message);
  @override
  String toString() => message;
}

/// Handles salted iterated password hashing, secure session token storage,
/// and strict Role-Based Access Control (RBAC) enforcement.
class SecurityService {
  SecurityService._();

  static const int _iterations = 12000;
  static const String _sessionUserIdKey = 'rafeeq_session_user_id';
  static const String _supabaseUrlKey = 'rafeeq_supabase_url';
  static const String _supabaseAnonKey = 'rafeeq_supabase_anon_key';

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static String generateSalt([int byteLength = 24]) {
    final rng = Random.secure();
    final bytes = List<int>.generate(byteLength, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  /// Computes a slow salted iterated HMAC-SHA256 digest (safe offline KDF).
  static String hashPassword(String password, String salt) {
    final saltBytes = utf8.encode(salt);
    final pwdBytes = utf8.encode(password);
    var hmac = Hmac(sha256, saltBytes);
    var digest = hmac.convert(pwdBytes).bytes;
    for (int i = 1; i < _iterations; i++) {
      final combined = <int>[...digest, ...saltBytes, i & 0xFF];
      digest = hmac.convert(combined).bytes;
    }
    return base64UrlEncode(digest);
  }

  /// Constant-time comparison to avoid timing side-channels.
  static bool verifyPassword(String password, String salt, String expectedHash) {
    final actual = hashPassword(password, salt);
    if (actual.length != expectedHash.length) return false;
    int diff = 0;
    for (int i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
    }
    return diff == 0;
  }

  // Secure session storage (falls back silently in headless unit tests)
  static Future<void> saveSessionUserId(String userId) async {
    try {
      await _storage.write(key: _sessionUserIdKey, value: userId);
    } catch (_) {}
  }

  static Future<String?> readSessionUserId() async {
    try {
      return await _storage.read(key: _sessionUserIdKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearSession() async {
    try {
      await _storage.delete(key: _sessionUserIdKey);
    } catch (_) {}
  }

  // Optional Supabase credentials stored securely (NEVER hardcoded in source!)
  static Future<void> saveSupabaseConfig({required String url, required String anonKey}) async {
    await _storage.write(key: _supabaseUrlKey, value: url.trim());
    await _storage.write(key: _supabaseAnonKey, value: anonKey.trim());
  }

  static Future<({String url, String anonKey})?> readSupabaseConfig() async {
    try {
      final url = await _storage.read(key: _supabaseUrlKey);
      final key = await _storage.read(key: _supabaseAnonKey);
      if (url != null && url.isNotEmpty && key != null && key.isNotEmpty) {
        return (url: url, anonKey: key);
      }
    } catch (_) {}
    return null;
  }

  static Future<void> clearSupabaseConfig() async {
    try {
      await _storage.delete(key: _supabaseUrlKey);
      await _storage.delete(key: _supabaseAnonKey);
    } catch (_) {}
  }

  // Strict RBAC guard helpers
  static void requireAdmin(AppUser? actor) {
    if (actor == null || !actor.isActive || actor.role != AppConstants.roleAdmin) {
      throw const UnauthorizedAccessException('هذه العملية متاحة لمدير النظام فقط.');
    }
  }

  static void requireTeacherAccess({
    required AppUser? actor,
    required String? actorTeacherId,
    required String targetTeacherId,
  }) {
    if (actor == null || !actor.isActive) {
      throw const UnauthorizedAccessException('يرجى تسجيل الدخول بحساب نشط.');
    }
    if (actor.isAdmin) return;
    if (actor.isTeacher && actorTeacherId != null && actorTeacherId == targetTeacherId) {
      return;
    }
    throw const UnauthorizedAccessException('غير مصرح لك بالوصول إلى بيانات محفظ آخر.');
  }

  static void requireStudentAccess({
    required AppUser? actor,
    required String? actorTeacherId,
    required Student student,
    List<String> parentStudentIds = const [],
  }) {
    if (actor == null || !actor.isActive) {
      throw const UnauthorizedAccessException('يرجى تسجيل الدخول بحساب نشط.');
    }
    if (actor.isAdmin) return;
    if (actor.isTeacher && actorTeacherId != null && student.currentTeacherId == actorTeacherId) {
      return;
    }
    if (actor.isParent && parentStudentIds.contains(student.id)) {
      return;
    }
    throw const UnauthorizedAccessException('غير مصرح لك بالاطلاع على بيانات هذا الطالب.');
  }
}
