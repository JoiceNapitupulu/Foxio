import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../core/network/api_exception.dart';
import '../../core/storage/secure_token_storage.dart';
import '../../domain/entities/habit_entity.dart';
import '../../domain/repositories/habit_repository.dart';
import '../local/habit_local_datasource.dart';
import '../local/local_storage_service.dart';
import '../models/habit_model.dart';
import '../remote/habit_remote_datasource.dart';

class HabitRepositoryImpl implements HabitRepository {
  final HabitRemoteDataSource _remote;
  final HabitLocalDataSource _local;
  final LocalStorageService _localStorage;
  final SecureTokenStorage _secureStorage;

  static const Uuid _uuid = Uuid();
  static const int _habitCompletionPoints = 15;

  HabitRepositoryImpl(
    this._remote,
    this._local,
    this._localStorage,
    this._secureStorage,
  );

  int _calculateLevel(int totalPoints) {
    if (totalPoints <= 100) return 1;
    int level = 1;
    while (totalPoints > 25 * level * (level + 3)) {
      level++;
    }
    return level;
  }

  bool _isNetworkOrOfflineError(ApiException e) => e.statusCode == null;

  @override
  Future<List<HabitEntity>> getHabits() async {
    try {
      final remoteList = await _remote.getHabits();
      await _local.mergeRemoteHabits(remoteList);
      return _local.getActiveHabits();
    } on ApiException catch (e) {
      if (_isNetworkOrOfflineError(e)) {
        return _local.getActiveHabits();
      }
      rethrow;
    } catch (_) {
      return _local.getActiveHabits();
    }
  }

  @override
  Future<HabitEntity> createHabit({
    required String title,
    required HabitFrequency frequency,
  }) async {
    final now = DateTime.now();
    final id = _uuid.v4();

    final localHabit = HabitModel(
      id: id,
      title: title.trim(),
      frequency: frequency,
      currentStreak: 0,
      longestStreak: 0,
      isCompletedToday: false,
      createdAt: now,
      updatedAt: now,
      isDeleted: false,
      isSynced: false,
    );

    await _local.saveHabit(localHabit);

    try {
      final remoteHabit = await _remote.createHabit(
        id: id,
        title: title,
        frequency: frequency,
      );
      final synced = remoteHabit.copyWith(isSynced: true);
      await _local.saveHabit(synced);
      return synced;
    } on ApiException catch (e) {
      if (_isNetworkOrOfflineError(e)) {
        return localHabit;
      }
      rethrow;
    } catch (_) {
      return localHabit;
    }
  }

  @override
  Future<HabitEntity> updateHabit({
    required String id,
    required String title,
    required HabitFrequency frequency,
  }) async {
    final existing = _local.getById(id);
    final now = DateTime.now();

    final localUpdated = (existing ??
            HabitModel(
              id: id,
              title: title.trim(),
              frequency: frequency,
              createdAt: now,
              updatedAt: now,
            ))
        .copyWith(
      title: title.trim(),
      frequency: frequency,
      updatedAt: now,
      isSynced: false,
    );

    await _local.saveHabit(localUpdated);

    try {
      final remoteHabit = await _remote.updateHabit(
        id: id,
        title: title,
        frequency: frequency,
      );
      final synced = remoteHabit.copyWith(isSynced: true);
      await _local.saveHabit(synced);
      return synced;
    } on ApiException catch (e) {
      if (_isNetworkOrOfflineError(e)) {
        return localUpdated;
      }
      rethrow;
    } catch (_) {
      return localUpdated;
    }
  }

  @override
  Future<LogHabitResult> toggleLogToday({required HabitEntity habit}) async {
    final existing = _local.getById(habit.id) ?? HabitModel.fromEntity(habit);
    final bool targetCompleted = !existing.isCompletedToday;
    final todayKey = HabitEntity.todayDateKey();
    final now = DateTime.now();

    try {
      final res = await _remote.logHabitToday(
        id: existing.id,
        isCompleted: targetCompleted,
      );
      final synced = existing.copyWith(
        currentStreak: res.currentStreak,
        longestStreak: res.longestStreak,
        isCompletedToday: res.isCompleted,
        lastCompletedDate: res.isCompleted ? todayKey : null,
        clearLastCompletedDate: !res.isCompleted,
        updatedAt: now,
        isSynced: true,
      );
      await _local.saveHabit(synced);
      await _localStorage.upsertHabitLog(
        habitId: existing.id,
        dateKey: todayKey,
        isCompleted: res.isCompleted,
        loggedAt: now,
      );
      await _updateCachedUserStats(res.totalPoints, res.level);
      return LogHabitResult(
        habit: synced,
        pointsEarned: res.pointsEarned,
        totalPoints: res.totalPoints,
        level: res.level,
        leveledUp: res.leveledUp,
      );
    } on ApiException catch (e) {
      if (!_isNetworkOrOfflineError(e)) rethrow;
    } catch (_) {
      // Offline fallback below
    }

    final int nextStreak = targetCompleted
        ? existing.currentStreak + 1
        : math.max(0, existing.currentStreak - 1);
    final int nextLongest = math.max(existing.longestStreak, nextStreak);
    final int pointsDelta =
        targetCompleted ? _habitCompletionPoints : -_habitCompletionPoints;

    final updated = existing.copyWith(
      currentStreak: nextStreak,
      longestStreak: nextLongest,
      isCompletedToday: targetCompleted,
      lastCompletedDate: targetCompleted ? todayKey : null,
      clearLastCompletedDate: !targetCompleted,
      updatedAt: now,
      isSynced: false,
    );
    await _local.saveHabit(updated);
    await _localStorage.upsertHabitLog(
      habitId: existing.id,
      dateKey: todayKey,
      isCompleted: targetCompleted,
      loggedAt: now,
    );

    final cachedUser = _localStorage.getUser() ??
        await _secureStorage.getUserJson() ??
        <String, dynamic>{};
    final int oldPoints = (cachedUser['totalPoints'] as num?)?.toInt() ?? 0;
    final int oldLevel = (cachedUser['level'] as num?)?.toInt() ?? 1;
    final int newTotalPoints = math.max(0, oldPoints + pointsDelta);
    final int newLevel = _calculateLevel(newTotalPoints);
    final bool leveledUp = newLevel > oldLevel;

    await _updateCachedUserStats(newTotalPoints, newLevel);

    return LogHabitResult(
      habit: updated,
      pointsEarned: pointsDelta,
      totalPoints: newTotalPoints,
      level: newLevel,
      leveledUp: leveledUp,
    );
  }

  @override
  Future<void> deleteHabit(String id) async {
    final existing = _local.getById(id);
    final now = DateTime.now();

    if (existing != null) {
      await _local.saveHabit(
        existing.copyWith(
          isDeleted: true,
          updatedAt: now,
          isSynced: false,
        ),
      );
    }

    try {
      await _remote.deleteHabit(id);
      if (existing != null) {
        await _local.saveHabit(
          existing.copyWith(
            isDeleted: true,
            updatedAt: now,
            isSynced: true,
          ),
        );
      }
    } on ApiException catch (e) {
      if (_isNetworkOrOfflineError(e)) {
        return;
      }
      rethrow;
    } catch (_) {
      // Kept soft-deleted locally with isSynced=false
    }
  }

  Future<void> _updateCachedUserStats(int totalPoints, int level) async {
    final cachedUser =
        _localStorage.getUser() ?? await _secureStorage.getUserJson();
    if (cachedUser != null) {
      cachedUser['totalPoints'] = totalPoints;
      cachedUser['level'] = level;
      await _localStorage.saveUser(cachedUser);
      await _secureStorage.saveUserJson(cachedUser);
    }
  }
}

final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  final remote = ref.watch(habitRemoteDataSourceProvider);
  final local = ref.watch(habitLocalDataSourceProvider);
  final localStorage = ref.watch(localStorageServiceProvider);
  final secureStorage = ref.watch(secureTokenStorageProvider);
  return HabitRepositoryImpl(remote, local, localStorage, secureStorage);
});
