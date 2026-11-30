import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/local_storage_service.dart';
import '../../data/models/stats_models.dart';
import '../../data/remote/stats_remote_datasource.dart';
import '../../domain/entities/habit_entity.dart';
import 'auth_provider.dart';
import 'habit_provider.dart';
import 'todo_provider.dart';

class StatsState {
  final StatsOverviewModel? overview;
  final WeeklyStatsModel? weekly;
  final bool isLoading;
  final bool isOfflineData;
  final String? errorMessage;

  const StatsState({
    this.overview,
    this.weekly,
    this.isLoading = false,
    this.isOfflineData = false,
    this.errorMessage,
  });

  StatsState copyWith({
    StatsOverviewModel? overview,
    WeeklyStatsModel? weekly,
    bool? isLoading,
    bool? isOfflineData,
    String? errorMessage,
    bool clearError = false,
  }) {
    return StatsState(
      overview: overview ?? this.overview,
      weekly: weekly ?? this.weekly,
      isLoading: isLoading ?? this.isLoading,
      isOfflineData: isOfflineData ?? this.isOfflineData,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class StatsNotifier extends Notifier<StatsState> {
  @override
  StatsState build() {
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.status != AuthStatus.authenticated &&
          next.status == AuthStatus.authenticated) {
        loadStats();
      } else if (next.status == AuthStatus.unauthenticated) {
        state = const StatsState();
      }
    });

    if (ref.read(authProvider).status == AuthStatus.authenticated) {
      Future.microtask(loadStats);
    }

    return const StatsState();
  }

  Future<void> loadStats() async {
    final authState = ref.read(authProvider);
    if (authState.status != AuthStatus.authenticated) return;
    if (authState.isLocalOnly) {
      final fallback = _buildOfflineFallback();
      state = state.copyWith(
        overview: fallback.$1,
        weekly: fallback.$2,
        isLoading: false,
        isOfflineData: true,
        clearError: true,
      );
      return;
    }
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final remote = ref.read(statsRemoteDataSourceProvider);
      final results = await Future.wait([
        remote.getOverview(),
        remote.getWeeklyStats(),
      ]);

      state = state.copyWith(
        overview: results[0] as StatsOverviewModel,
        weekly: results[1] as WeeklyStatsModel,
        isLoading: false,
        isOfflineData: false,
      );
    } catch (_) {
      final fallback = _buildOfflineFallback();
      state = state.copyWith(
        overview: fallback.$1,
        weekly: fallback.$2,
        isLoading: false,
        isOfflineData: true,
      );
    }
  }

  (StatsOverviewModel, WeeklyStatsModel) _buildOfflineFallback() {
    final user = ref.read(authProvider).user;
    final todos = ref.read(todoProvider).todos;
    final habits = ref.read(habitProvider).habits;
    final cachedLogs = ref.read(localStorageServiceProvider).getHabitLogs();

    final totalTodos = todos.length;
    final completedTodos = todos.where((t) => t.isCompleted).length;
    final double completionRate = totalTodos > 0
        ? double.parse((completedTodos / totalTodos * 100).toStringAsFixed(1))
        : 0.0;

    final totalHabits = habits.length;
    final activeStreaks = habits.where((h) => h.currentStreak > 0).length;
    final longestStreak = habits.isEmpty
        ? 0
        : habits.map((h) => h.longestStreak).reduce(math.max);

    final overview = StatsOverviewModel(
      totalTodos: totalTodos,
      completedTodos: completedTodos,
      completionRate: completionRate,
      totalHabits: totalHabits,
      activeStreaks: activeStreaks,
      longestStreak: longestStreak,
      level: user?.level ?? 1,
      totalPoints: user?.totalPoints ?? 0,
    );

    final todayUtc = DateTime.now().toUtc();
    final sevenDaysAgoUtc = DateTime.utc(
      todayUtc.year,
      todayUtc.month,
      todayUtc.day,
    ).subtract(const Duration(days: 6));

    final List<DailyStatModel> days = [];
    int weeklyTotal = 0;

    for (int i = 0; i < 7; i++) {
      final date = sevenDaysAgoUtc.add(Duration(days: i));
      final dateKey = HabitEntity.todayDateKey(date);

      final todosCount = todos.where((t) {
        if (!t.isCompleted) return false;
        return HabitEntity.todayDateKey(t.updatedAt) == dateKey;
      }).length;

      final habitsCount = cachedLogs.where((l) {
        return l['date'] == dateKey && l['isCompleted'] == true;
      }).length;

      days.add(
        DailyStatModel(
          date: dateKey,
          todosCompleted: todosCount,
          habitsCompleted: habitsCount,
        ),
      );
      weeklyTotal += todosCount + habitsCount;
    }

    return (
      overview,
      WeeklyStatsModel(days: days, totalCompletedThisWeek: weeklyTotal),
    );
  }
}

final statsProvider = NotifierProvider<StatsNotifier, StatsState>(
  StatsNotifier.new,
);
