import 'dart:async';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/dio_client.dart';
import '../../data/repositories/habit_repository_impl.dart';
import '../../domain/entities/habit_entity.dart';
import '../../domain/repositories/habit_repository.dart';
import 'auth_provider.dart';
import 'todo_provider.dart' show MascotMood;

class HabitState {
  final List<HabitEntity> habits;
  final bool isLoading;
  final MascotMood mascotMood;
  final String? rewardBannerText;
  final String? errorMessage;

  const HabitState({
    this.habits = const [],
    this.isLoading = false,
    this.mascotMood = MascotMood.idle,
    this.rewardBannerText,
    this.errorMessage,
  });

  int get totalCount => habits.length;

  int get completedTodayCount =>
      habits.where((h) => h.isCompletedToday).length;

  int get unsyncedCount => habits.where((h) => !h.isSynced).length;

  int get bestActiveStreak => habits.isEmpty
      ? 0
      : habits.map((h) => h.currentStreak).reduce(math.max);

  HabitState copyWith({
    List<HabitEntity>? habits,
    bool? isLoading,
    MascotMood? mascotMood,
    String? rewardBannerText,
    bool clearRewardBanner = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HabitState(
      habits: habits ?? this.habits,
      isLoading: isLoading ?? this.isLoading,
      mascotMood: mascotMood ?? this.mascotMood,
      rewardBannerText: clearRewardBanner
          ? null
          : (rewardBannerText ?? this.rewardBannerText),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class HabitNotifier extends Notifier<HabitState> {
  Timer? _moodResetTimer;

  @override
  HabitState build() {
    ref.onDispose(() {
      _moodResetTimer?.cancel();
    });

    ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.status != AuthStatus.authenticated &&
          next.status == AuthStatus.authenticated) {
        loadHabits();
      } else if (next.status == AuthStatus.unauthenticated) {
        _moodResetTimer?.cancel();
        state = const HabitState();
      }
    });

    if (ref.read(authProvider).status == AuthStatus.authenticated) {
      Future.microtask(loadHabits);
    }

    return const HabitState();
  }

  HabitRepository get _repo => ref.read(habitRepositoryProvider);

  List<HabitEntity> _sorted(List<HabitEntity> items) {
    final copy = List<HabitEntity>.from(items);
    copy.sort((a, b) {
      if (a.isCompletedToday != b.isCompletedToday) {
        return a.isCompletedToday ? 1 : -1;
      }
      if (a.currentStreak != b.currentStreak) {
        return b.currentStreak.compareTo(a.currentStreak);
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return copy;
  }

  Future<void> loadHabits() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = await _repo.getHabits();
      state = state.copyWith(habits: _sorted(list), isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: DioClient.parseErrorMessage(e),
      );
    }
  }

  void refreshFromLocal(List<HabitEntity> localHabits) {
    state = state.copyWith(habits: _sorted(localHabits));
  }

  Future<bool> addHabit({
    required String title,
    required HabitFrequency frequency,
  }) async {
    state = state.copyWith(clearError: true);
    try {
      final created = await _repo.createHabit(
        title: title,
        frequency: frequency,
      );
      state = state.copyWith(habits: _sorted([...state.habits, created]));
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: DioClient.parseErrorMessage(e));
      return false;
    }
  }

  Future<bool> editHabit({
    required String id,
    required String title,
    required HabitFrequency frequency,
  }) async {
    state = state.copyWith(clearError: true);
    try {
      final updated = await _repo.updateHabit(
        id: id,
        title: title,
        frequency: frequency,
      );
      final updatedList =
          state.habits.map((h) => h.id == id ? updated : h).toList();
      state = state.copyWith(habits: _sorted(updatedList));
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: DioClient.parseErrorMessage(e));
      return false;
    }
  }

  Future<void> toggleHabitToday(HabitEntity habit) async {
    state = state.copyWith(clearError: true);
    try {
      final result = await _repo.toggleLogToday(habit: habit);
      final updatedList = state.habits
          .map((h) => h.id == habit.id ? result.habit : h)
          .toList();
      state = state.copyWith(habits: _sorted(updatedList));

      ref.read(authProvider.notifier).updatePointsAndLevel(
            totalPoints: result.totalPoints,
            level: result.level,
          );

      if (result.habit.isCompletedToday) {
        final nextMood =
            result.leveledUp ? MascotMood.levelUp : MascotMood.excited;
        final bannerText = result.leveledUp
            ? 'Level Up ke Lv.${result.level}! +${result.pointsEarned} pts'
            : (result.pointsEarned > 0
                ? 'Mantap! Habit selesai (+${result.pointsEarned} pts) · Streak ${result.habit.currentStreak}'
                : 'Mantap! Habit selesai · Streak ${result.habit.currentStreak}');

        state = state.copyWith(
          mascotMood: nextMood,
          rewardBannerText: bannerText,
        );

        _moodResetTimer?.cancel();
        _moodResetTimer = Timer(const Duration(seconds: 4), () {
          state = state.copyWith(
            mascotMood: MascotMood.idle,
            clearRewardBanner: true,
          );
        });
      } else {
        _moodResetTimer?.cancel();
        state = state.copyWith(
          mascotMood: MascotMood.idle,
          clearRewardBanner: true,
        );
      }
    } catch (e) {
      state = state.copyWith(errorMessage: DioClient.parseErrorMessage(e));
    }
  }

  Future<void> deleteHabit(String id) async {
    final previous = state.habits;
    state = state.copyWith(
      habits: state.habits.where((h) => h.id != id).toList(),
      clearError: true,
    );
    try {
      await _repo.deleteHabit(id);
    } catch (e) {
      state = state.copyWith(
        habits: previous,
        errorMessage: DioClient.parseErrorMessage(e),
      );
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final habitProvider = NotifierProvider<HabitNotifier, HabitState>(
  HabitNotifier.new,
);
