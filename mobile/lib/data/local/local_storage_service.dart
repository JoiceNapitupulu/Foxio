import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

class LocalStorageService {
  static const String authBoxName = 'foxio_auth';
  static const String todosBoxName = 'foxio_todos';
  static const String habitsBoxName = 'foxio_habits';

  static const String _tokenKey = 'jwt_token';
  static const String _userKey = 'current_user';
  static const String _lastSyncedAtKey = 'last_synced_at';
  static const String _habitLogsKey = 'habit_logs_cache';
  static const String _reminderSettingsKey = 'reminder_settings';
  static const String _focusStatsKey = 'focus_daily_stats';
  static const String _focusDurationsKey = 'focus_custom_durations';
  static const String _onboardingSeenKey = 'onboarding_seen';
  static const String _shopStateKey = 'fox_shop_state';
  static const String _localOnlyModeKey = 'local_only_mode';
  static const String _serverBaseUrlKey = 'custom_server_base_url';

  /// Inisialisasi Hive dan buka semua box utama sebelum runApp().
  static Future<void> init() async {
    await Hive.initFlutter();
    await Future.wait([
      Hive.openBox(authBoxName),
      Hive.openBox(todosBoxName),
      Hive.openBox(habitsBoxName),
    ]);
  }

  Box get _authBox => Hive.box(authBoxName);
  Box? get _openAuthBox => Hive.isBoxOpen(authBoxName) ? Hive.box(authBoxName) : null;
  Box get todosBox => Hive.box(todosBoxName);
  Box get habitsBox => Hive.box(habitsBoxName);

  // --- Auth & Token ---

  Future<void> saveToken(String token) async {
    await _authBox.put(_tokenKey, token);
  }

  String? getToken() {
    return _authBox.get(_tokenKey) as String?;
  }

  bool get hasToken {
    final token = getToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> saveUser(Map<String, dynamic> userJson) async {
    if (_openAuthBox == null) return;
    await _authBox.put(_userKey, Map<String, dynamic>.from(userJson));
    await _authBox.flush();
  }

  Map<String, dynamic>? getUser() {
    final raw = _openAuthBox?.get(_userKey);
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return null;
  }

  String _avatarKey(String userId) => 'avatar_$userId';
  String _avatarDirtyKey(String userId) => 'avatar_dirty_$userId';

  Future<void> saveUserAvatar(
    String userId,
    String? avatarData, {
    bool isDirty = false,
  }) async {
    if (_openAuthBox == null) return;
    if (avatarData == null || avatarData.trim().isEmpty) {
      await _authBox.delete(_avatarKey(userId));
    } else {
      await _authBox.put(_avatarKey(userId), avatarData.trim());
    }
    await _authBox.put(_avatarDirtyKey(userId), isDirty);
    await _authBox.flush();
  }

  String? getUserAvatar(String userId) {
    final raw = _openAuthBox?.get(_avatarKey(userId)) as String?;
    if (raw == null || raw.trim().isEmpty) return null;
    return raw;
  }

  bool isUserAvatarDirty(String userId) {
    return _openAuthBox?.get(_avatarDirtyKey(userId)) == true;
  }

  // --- Sync Metadata ---

  Future<void> saveLastSyncedAt(DateTime timestamp) async {
    if (_openAuthBox == null) return;
    await _authBox.put(_lastSyncedAtKey, timestamp.toUtc().toIso8601String());
    await _authBox.flush();
  }

  DateTime? getLastSyncedAt() {
    final raw = _openAuthBox?.get(_lastSyncedAtKey) as String?;
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  // --- Habit Log History Cache (for Calendar & Stats) ---

  Future<void> saveHabitLogs(List<Map<String, dynamic>> logs) async {
    if (_openAuthBox == null) return;
    await _authBox.put(_habitLogsKey, logs);
    await _authBox.flush();
  }

  List<Map<String, dynamic>> getHabitLogs() {
    final raw = _openAuthBox?.get(_habitLogsKey);
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  Future<void> upsertHabitLog({
    required String habitId,
    required String dateKey,
    required bool isCompleted,
    required DateTime loggedAt,
  }) async {
    final logs = getHabitLogs();
    final entry = <String, dynamic>{
      'habitId': habitId,
      'date': dateKey,
      'isCompleted': isCompleted,
      'loggedAt': loggedAt.toUtc().toIso8601String(),
    };
    final index = logs.indexWhere(
      (l) => l['habitId'] == habitId && l['date'] == dateKey,
    );
    if (index >= 0) {
      logs[index] = entry;
    } else {
      logs.add(entry);
    }
    await saveHabitLogs(logs);
  }

  // --- Reminder Settings ---

  Future<void> saveReminderSettings(Map<String, dynamic> settings) async {
    if (_openAuthBox == null) return;
    await _authBox.put(_reminderSettingsKey, settings);
    await _authBox.flush();
  }

  Map<String, dynamic> getReminderSettings() {
    final raw = _openAuthBox?.get(_reminderSettingsKey);
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return {};
  }

  // --- Focus Daily Stats ---

  Future<void> saveFocusDailyStats({
    required String dateKey,
    required int sessions,
    required int minutes,
  }) async {
    if (_openAuthBox == null) return;
    await _authBox.put(_focusStatsKey, {
      'dateKey': dateKey,
      'sessions': sessions,
      'minutes': minutes,
    });
    await _authBox.flush();
  }

  ({int sessions, int minutes}) getFocusDailyStats(String dateKey) {
    final raw = _openAuthBox?.get(_focusStatsKey);
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      if (map['dateKey'] == dateKey) {
        return (
          sessions: (map['sessions'] as num?)?.toInt() ?? 0,
          minutes: (map['minutes'] as num?)?.toInt() ?? 0,
        );
      }
    }
    return (sessions: 0, minutes: 0);
  }

  // --- Focus Custom Durations ---

  Future<void> saveFocusDurations({
    required int focusMinutes,
    required int shortBreakMinutes,
    required int longBreakMinutes,
  }) async {
    if (_openAuthBox == null) return;
    await _authBox.put(_focusDurationsKey, {
      'focusMinutes': focusMinutes.clamp(1, 180),
      'shortBreakMinutes': shortBreakMinutes.clamp(1, 60),
      'longBreakMinutes': longBreakMinutes.clamp(1, 90),
    });
    await _authBox.flush();
  }

  ({int focusMinutes, int shortBreakMinutes, int longBreakMinutes})
  getFocusDurations() {
    final raw = _openAuthBox?.get(_focusDurationsKey);
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      return (
        focusMinutes: ((map['focusMinutes'] as num?)?.toInt() ?? 25).clamp(1, 180),
        shortBreakMinutes:
            ((map['shortBreakMinutes'] as num?)?.toInt() ?? 5).clamp(1, 60),
        longBreakMinutes:
            ((map['longBreakMinutes'] as num?)?.toInt() ?? 15).clamp(1, 90),
      );
    }
    return (focusMinutes: 25, shortBreakMinutes: 5, longBreakMinutes: 15);
  }

  // --- Onboarding ---

  bool hasSeenOnboarding() {
    return _openAuthBox?.get(_onboardingSeenKey) == true;
  }

  Future<void> setOnboardingSeen(bool value) async {
    if (_openAuthBox != null) {
      await _authBox.put(_onboardingSeenKey, value);
      await _authBox.flush();
    }
  }

  // --- Toko Aksesoris Mini Fox ---

  Future<void> saveShopState({
    required int spentPoints,
    required List<String> unlockedIds,
    required String? equippedId,
  }) async {
    if (_openAuthBox == null) return;
    await _authBox.put(_shopStateKey, {
      'spentPoints': spentPoints,
      'unlockedIds': unlockedIds,
      'equippedId': equippedId,
    });
    await _authBox.flush();
  }

  ({int spentPoints, List<String> unlockedIds, String? equippedId})
  getShopState() {
    final raw = _openAuthBox?.get(_shopStateKey);
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final rawIds = map['unlockedIds'];
      final unlockedIds = rawIds is List
          ? rawIds.map((e) => e.toString()).toList()
          : <String>[];
      return (
        spentPoints: (map['spentPoints'] as num?)?.toInt() ?? 0,
        unlockedIds: unlockedIds,
        equippedId: map['equippedId'] as String?,
      );
    }
    return (spentPoints: 0, unlockedIds: <String>[], equippedId: null);
  }

  // --- Mode Offline & Custom Server URL ---

  bool isLocalOnlyMode() {
    return _openAuthBox?.get(_localOnlyModeKey) == true;
  }

  Future<void> setLocalOnlyMode(bool value) async {
    if (_openAuthBox != null) {
      await _authBox.put(_localOnlyModeKey, value);
      await _authBox.flush();
    }
  }

  String? getServerBaseUrl() {
    final raw = _openAuthBox?.get(_serverBaseUrlKey);
    if (raw is String && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    return null;
  }

  Future<void> saveServerBaseUrl(String? url) async {
    if (_openAuthBox == null) return;
    final clean = url?.trim();
    if (clean == null || clean.isEmpty) {
      await _authBox.delete(_serverBaseUrlKey);
    } else {
      await _authBox.put(_serverBaseUrlKey, clean);
    }
    await _authBox.flush();
  }

  // --- Clear on Logout ---

  Future<void> clearAll() async {
    final seen = hasSeenOnboarding();
    final savedServerUrl = getServerBaseUrl();
    await Future.wait([
      _authBox.clear(),
      todosBox.clear(),
      habitsBox.clear(),
    ]);
    if (seen) {
      await _authBox.put(_onboardingSeenKey, true);
    }
    if (savedServerUrl != null) {
      await _authBox.put(_serverBaseUrlKey, savedServerUrl);
    }
    await Future.wait([
      _authBox.flush(),
      todosBox.flush(),
      habitsBox.flush(),
    ]);
  }
}

final localStorageServiceProvider = Provider<LocalStorageService>((ref) {
  return LocalStorageService();
});
