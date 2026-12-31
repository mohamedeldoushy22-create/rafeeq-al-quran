import 'package:flutter/foundation.dart';
import '../core/utils/date_utils.dart';
import '../models/models.dart';
import '../services/app_repository.dart';
import '../services/notification_service.dart';
import '../services/security_service.dart';
import '../services/sync_service.dart';

/// Central application state managing session auth, role routing,
/// unread notifications counter, and offline sync status.
class AppState extends ChangeNotifier {
  AppState({AppRepository? repository}) : repo = repository ?? AppRepository();

  final AppRepository repo;

  bool isInitializing = true;
  bool hasAdmin = false;
  AppUser? currentUser;
  Teacher? currentTeacher;
  ParentRecord? currentParent;

  int unreadNotifications = 0;
  int pendingSyncCount = 0;
  int dataVersion = 0;

  bool get isLoggedIn => currentUser != null;
  String? get actorTeacherId => currentTeacher?.id;

  Future<void> bootstrap() async {
    isInitializing = true;
    notifyListeners();
    try {
      AppDateUtils.init();
      await NotificationService.init();
      hasAdmin = await repo.hasAnyAdmin();

      if (hasAdmin) {
        final savedUserId = await SecurityService.readSessionUserId();
        if (savedUserId != null) {
          final user = await repo.getUserById(savedUserId);
          if (user != null && user.isActive) {
            await _bindUser(user);
          } else {
            await SecurityService.clearSession();
          }
        }
      }
      pendingSyncCount = await repo.getPendingSyncCount();
    } finally {
      isInitializing = false;
      notifyListeners();
    }
  }

  Future<void> _bindUser(AppUser user) async {
    currentUser = user;
    currentTeacher = user.isTeacher ? await repo.getTeacherByUserId(user.id) : null;
    currentParent = user.isParent ? await repo.getParentByUserId(user.id) : null;
    await SecurityService.saveSessionUserId(user.id);
    await repo.refreshSmartNotifications(actor: user, actorTeacherId: currentTeacher?.id);
    await refreshCounters();
  }

  Future<AppUser> setupAdmin({
    required String fullName,
    required String username,
    required String password,
    String? email,
    String? phone,
  }) async {
    final admin = await repo.createInitialAdmin(
      fullName: fullName,
      username: username,
      password: password,
      email: email,
      phone: phone,
    );
    hasAdmin = true;
    await _bindUser(admin);
    notifyListeners();
    return admin;
  }

  Future<bool> login(String username, String password) async {
    final user = await repo.authenticate(username, password);
    if (user == null) return false;
    await _bindUser(user);
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    await SecurityService.clearSession();
    currentUser = null;
    currentTeacher = null;
    currentParent = null;
    unreadNotifications = 0;
    notifyListeners();
  }

  Future<void> refreshCounters() async {
    if (currentUser != null) {
      final notifs = await repo.getNotifications(actor: currentUser!);
      unreadNotifications = notifs.where((n) => !n.isRead).length;
    }
    pendingSyncCount = await repo.getPendingSyncCount();
    notifyListeners();
  }

  void notifyDataChanged() {
    dataVersion++;
    refreshCounters();
  }

  Future<SyncResult> triggerSync() async {
    final res = await SyncService.syncPendingQueue();
    await refreshCounters();
    return res;
  }
}
