import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/dio_client.dart';
import '../../core/storage/secure_token_storage.dart';
import '../../data/local/habit_local_datasource.dart';
import '../../data/local/local_storage_service.dart';
import '../../data/local/todo_local_datasource.dart';
import '../../data/models/sync_models.dart';
import '../../data/remote/sync_remote_datasource.dart';
import '../../domain/entities/habit_entity.dart';
import 'auth_provider.dart';
import 'habit_provider.dart';
import 'stats_provider.dart';
import 'todo_provider.dart';

class SyncState {
  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final String? errorMessage;
  final int syncedItemsCount;

  const SyncState({
    this.isSyncing = false,
    this.lastSyncedAt,
    this.errorMessage,
    this.syncedItemsCount = 0,
  });

  SyncState copyWith({
    bool? isSyncing,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
    String? errorMessage,
    bool clearError = false,
    int? syncedItemsCount,
  }) {
    return SyncState(
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt:
          clearLastSyncedAt ? null : (lastSyncedAt ?? this.lastSyncedAt),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      syncedItemsCount: syncedItemsCount ?? this.syncedItemsCount,
    );
  }
}

class SyncNotifier extends Notifier<SyncState> {
  @override
  SyncState build() {
    final initialLastSync =
        ref.read(localStorageServiceProvider).getLastSyncedAt();

    ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.status != AuthStatus.authenticated &&
          next.status == AuthStatus.authenticated &&
          !next.isLocalOnly) {
        Future.microtask(() => syncNow(silent: true));
      } else if (next.status == AuthStatus.unauthenticated) {
        state = const SyncState();
      }
    });

    final authState = ref.read(authProvider);
    if (authState.status == AuthStatus.authenticated &&
        !authState.isLocalOnly) {
      Future.microtask(() => syncNow(silent: true));
    }

    return SyncState(lastSyncedAt: initialLastSync);
  }

  Future<bool> syncNow({bool silent = false}) async {
    if (state.isSyncing) return false;
    final authState = ref.read(authProvider);
    if (authState.status != AuthStatus.authenticated || authState.isLocalOnly) {
      return false;
    }

    state = state.copyWith(isSyncing: true, clearError: true);

    try {
      final localStorage = ref.read(localStorageServiceProvider);
      final todoLocal = ref.read(todoLocalDataSourceProvider);
      final habitLocal = ref.read(habitLocalDataSourceProvider);
      final remote = ref.read(syncRemoteDataSourceProvider);
      final secureStorage = ref.read(secureTokenStorageProvider);

      final unsyncedTodos = todoLocal.getUnsyncedTodos();
      final unsyncedHabits = habitLocal.getUnsyncedHabits();
      final cachedLogs = localStorage.getHabitLogs();
      final todayKey = HabitEntity.todayDateKey();

      final List<HabitLogSyncModel> habitLogsToPush = [];
      for (final habit in unsyncedHabits.where((h) => !h.isDeleted)) {
        final matching = cachedLogs.where(
          (l) => l['habitId'] == habit.id && l['date'] == todayKey,
        );
        if (matching.isNotEmpty) {
          habitLogsToPush.add(HabitLogSyncModel.fromJson(matching.last));
        } else if (habit.isCompletedToday) {
          habitLogsToPush.add(
            HabitLogSyncModel(
              habitId: habit.id,
              date: todayKey,
              isCompleted: true,
              loggedAt: habit.updatedAt,
            ),
          );
        }
      }

      final pull = await remote.syncBatch(
        lastSyncedAt: state.lastSyncedAt,
        todos: unsyncedTodos,
        habits: unsyncedHabits,
        habitLogs: habitLogsToPush,
      );

      // Merge pulled habit logs into local Hive history cache
      final Map<String, Map<String, dynamic>> mergedLogMap = {};
      for (final item in cachedLogs) {
        final key = '${item['habitId']}|${item['date']}';
        mergedLogMap[key] = item;
      }
      for (final log in pull.habitLogs) {
        final key = '${log.habitId}|${log.date}';
        mergedLogMap[key] = log.toJson();
      }
      final mergedLogs = mergedLogMap.values.toList();
      await localStorage.saveHabitLogs(mergedLogs);

      final completedTodayHabitIds = mergedLogs
          .where((l) => l['date'] == todayKey && l['isCompleted'] == true)
          .map((l) => (l['habitId'] ?? '').toString())
          .where((id) => id.isNotEmpty)
          .toSet();

      await todoLocal.applySyncResult(
        pushedIds: unsyncedTodos.map((t) => t.id).toList(),
        serverTodos: pull.todos,
      );

      await habitLocal.applySyncResult(
        pushedIds: unsyncedHabits.map((h) => h.id).toList(),
        serverHabits: pull.habits,
        completedTodayHabitIds: completedTodayHabitIds,
      );

      await localStorage.saveLastSyncedAt(pull.serverTimestamp);

      final cachedUser = await secureStorage.getUserJson();
      if (cachedUser != null) {
        cachedUser['totalPoints'] = pull.totalPoints;
        cachedUser['level'] = pull.level;
        await secureStorage.saveUserJson(cachedUser);
      }

      ref.read(authProvider.notifier).updatePointsAndLevel(
            totalPoints: pull.totalPoints,
            level: pull.level,
          );
      ref.read(todoProvider.notifier).refreshFromLocal(
            todoLocal.getActiveTodos(),
          );
      ref.read(habitProvider.notifier).refreshFromLocal(
            habitLocal.getActiveHabits(),
          );
      ref.read(statsProvider.notifier).loadStats();

      final syncedCount = unsyncedTodos.length +
          unsyncedHabits.length +
          pull.todos.length +
          pull.habits.length;

      state = state.copyWith(
        isSyncing: false,
        lastSyncedAt: pull.serverTimestamp,
        syncedItemsCount: syncedCount,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        errorMessage: silent ? null : DioClient.parseErrorMessage(e),
      );
      return false;
    }
  }
}

final syncProvider = NotifierProvider<SyncNotifier, SyncState>(
  SyncNotifier.new,
);
