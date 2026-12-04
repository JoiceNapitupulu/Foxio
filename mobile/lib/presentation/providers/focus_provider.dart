import 'dart:async';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/storage/secure_token_storage.dart';
import '../../data/local/local_storage_service.dart';
import '../../domain/entities/habit_entity.dart';
import 'auth_provider.dart';

enum FocusPhase {
  focus,
  shortBreak,
  longBreak;

  String get label {
    switch (this) {
      case FocusPhase.focus:
        return 'Fokus';
      case FocusPhase.shortBreak:
        return 'Istirahat';
      case FocusPhase.longBreak:
        return 'Rehat Panjang';
    }
  }
}

class FocusState {
  final FocusPhase phase;
  final int focusDurationMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;
  final int totalSeconds;
  final int remainingSeconds;
  final bool isRunning;
  final bool soundEnabled;
  final String? selectedTaskId;
  final String? selectedTaskTitle;
  final int completedSessionsToday;
  final int totalFocusMinutesToday;
  final String? bannerMessage;

  const FocusState({
    this.phase = FocusPhase.focus,
    this.focusDurationMinutes = 25,
    this.shortBreakMinutes = 5,
    this.longBreakMinutes = 15,
    this.totalSeconds = 25 * 60,
    this.remainingSeconds = 25 * 60,
    this.isRunning = false,
    this.soundEnabled = true,
    this.selectedTaskId,
    this.selectedTaskTitle,
    this.completedSessionsToday = 0,
    this.totalFocusMinutesToday = 0,
    this.bannerMessage,
  });

  String get formattedTime {
    final safe = math.max(0, remainingSeconds);
    final mins = (safe ~/ 60).toString().padLeft(2, '0');
    final secs = (safe % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  double get progress {
    if (totalSeconds <= 0) return 0.0;
    return ((totalSeconds - remainingSeconds) / totalSeconds).clamp(0.0, 1.0);
  }

  FocusState copyWith({
    FocusPhase? phase,
    int? focusDurationMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? totalSeconds,
    int? remainingSeconds,
    bool? isRunning,
    bool? soundEnabled,
    String? selectedTaskId,
    String? selectedTaskTitle,
    bool clearSelectedTask = false,
    int? completedSessionsToday,
    int? totalFocusMinutesToday,
    String? bannerMessage,
    bool clearBanner = false,
  }) {
    return FocusState(
      phase: phase ?? this.phase,
      focusDurationMinutes: focusDurationMinutes ?? this.focusDurationMinutes,
      shortBreakMinutes: shortBreakMinutes ?? this.shortBreakMinutes,
      longBreakMinutes: longBreakMinutes ?? this.longBreakMinutes,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isRunning: isRunning ?? this.isRunning,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      selectedTaskId:
          clearSelectedTask ? null : (selectedTaskId ?? this.selectedTaskId),
      selectedTaskTitle: clearSelectedTask
          ? null
          : (selectedTaskTitle ?? this.selectedTaskTitle),
      completedSessionsToday:
          completedSessionsToday ?? this.completedSessionsToday,
      totalFocusMinutesToday:
          totalFocusMinutesToday ?? this.totalFocusMinutesToday,
      bannerMessage:
          clearBanner ? null : (bannerMessage ?? this.bannerMessage),
    );
  }
}

class FocusNotifier extends Notifier<FocusState> {
  Timer? _timer;
  static const int _focusRewardPoints = 15;

  @override
  FocusState build() {
    ref.onDispose(() {
      _timer?.cancel();
    });

    final todayKey = HabitEntity.todayDateKey();
    final local = ref.read(localStorageServiceProvider);
    final savedStats = local.getFocusDailyStats(todayKey);
    final savedDurations = local.getFocusDurations();

    return FocusState(
      focusDurationMinutes: savedDurations.focusMinutes,
      shortBreakMinutes: savedDurations.shortBreakMinutes,
      longBreakMinutes: savedDurations.longBreakMinutes,
      totalSeconds: savedDurations.focusMinutes * 60,
      remainingSeconds: savedDurations.focusMinutes * 60,
      completedSessionsToday: savedStats.sessions,
      totalFocusMinutesToday: savedStats.minutes,
    );
  }

  int _durationSecondsFor(
    FocusPhase phase, {
    int? focusMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
  }) {
    switch (phase) {
      case FocusPhase.focus:
        return (focusMinutes ?? state.focusDurationMinutes) * 60;
      case FocusPhase.shortBreak:
        return (shortBreakMinutes ?? state.shortBreakMinutes) * 60;
      case FocusPhase.longBreak:
        return (longBreakMinutes ?? state.longBreakMinutes) * 60;
    }
  }

  int _calculateLevel(int totalPoints) {
    if (totalPoints <= 100) return 1;
    int level = 1;
    while (totalPoints > 25 * level * (level + 3)) {
      level++;
    }
    return level;
  }

  void toggleStartPause() {
    if (state.isRunning) {
      _timer?.cancel();
      state = state.copyWith(isRunning: false);
      return;
    }

    state = state.copyWith(isRunning: true, clearBanner: true);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.remainingSeconds > 1) {
        state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
      } else {
        _timer?.cancel();
        _handlePhaseCompleted();
      }
    });
  }

  void reset() {
    _timer?.cancel();
    final full = _durationSecondsFor(state.phase);
    state = state.copyWith(
      isRunning: false,
      totalSeconds: full,
      remainingSeconds: full,
      clearBanner: true,
    );
  }

  void switchPhase(FocusPhase phase) {
    _timer?.cancel();
    final full = _durationSecondsFor(phase);
    state = state.copyWith(
      phase: phase,
      isRunning: false,
      totalSeconds: full,
      remainingSeconds: full,
      clearBanner: true,
    );
  }

  void setFocusMinutes(int minutes) {
    if (state.isRunning) return;
    final cleanFocus = minutes.clamp(1, 180);
    final full = _durationSecondsFor(
      state.phase,
      focusMinutes: cleanFocus,
    );
    state = state.copyWith(
      focusDurationMinutes: cleanFocus,
      totalSeconds: state.phase == FocusPhase.focus ? full : state.totalSeconds,
      remainingSeconds:
          state.phase == FocusPhase.focus ? full : state.remainingSeconds,
      clearBanner: true,
    );
    unawaited(
      ref.read(localStorageServiceProvider).saveFocusDurations(
            focusMinutes: cleanFocus,
            shortBreakMinutes: state.shortBreakMinutes,
            longBreakMinutes: state.longBreakMinutes,
          ),
    );
  }

  void setCustomDurations({
    required int focusMinutes,
    required int shortBreakMinutes,
    required int longBreakMinutes,
  }) {
    final cleanFocus = focusMinutes.clamp(1, 180);
    final cleanShort = shortBreakMinutes.clamp(1, 60);
    final cleanLong = longBreakMinutes.clamp(1, 90);

    _timer?.cancel();
    final full = _durationSecondsFor(
      state.phase,
      focusMinutes: cleanFocus,
      shortBreakMinutes: cleanShort,
      longBreakMinutes: cleanLong,
    );

    state = state.copyWith(
      focusDurationMinutes: cleanFocus,
      shortBreakMinutes: cleanShort,
      longBreakMinutes: cleanLong,
      isRunning: false,
      totalSeconds: full,
      remainingSeconds: full,
      clearBanner: true,
    );

    unawaited(
      ref.read(localStorageServiceProvider).saveFocusDurations(
            focusMinutes: cleanFocus,
            shortBreakMinutes: cleanShort,
            longBreakMinutes: cleanLong,
          ),
    );
  }

  void selectTask({String? id, String? title}) {
    if (id == null || title == null) {
      state = state.copyWith(clearSelectedTask: true);
    } else {
      state = state.copyWith(selectedTaskId: id, selectedTaskTitle: title);
    }
  }

  void toggleSound() {
    state = state.copyWith(soundEnabled: !state.soundEnabled);
  }

  Future<bool> testChime() {
    return ref.read(soundServiceProvider).playFocusChime();
  }

  void skipPhase() {
    _timer?.cancel();
    final nextPhase = state.phase == FocusPhase.focus
        ? FocusPhase.shortBreak
        : FocusPhase.focus;
    final full = _durationSecondsFor(nextPhase);
    state = state.copyWith(
      phase: nextPhase,
      isRunning: false,
      totalSeconds: full,
      remainingSeconds: full,
      clearBanner: true,
    );
  }

  void clearBanner() {
    state = state.copyWith(clearBanner: true);
  }

  Future<void> _handlePhaseCompleted() async {
    if (state.soundEnabled) {
      unawaited(ref.read(soundServiceProvider).playFocusChime());
    }

    if (state.phase == FocusPhase.focus) {
      unawaited(
        ref
            .read(notificationServiceProvider)
            .showFocusCompleteNotification(isBreakFinished: false),
      );

      final newSessions = state.completedSessionsToday + 1;
      final newMinutes =
          state.totalFocusMinutesToday + state.focusDurationMinutes;

      try {
        await ref.read(localStorageServiceProvider).saveFocusDailyStats(
              dateKey: HabitEntity.todayDateKey(),
              sessions: newSessions,
              minutes: newMinutes,
            );
      } catch (_) {
        // Ignore when Hive box isn't opened in isolated tests
      }

      String banner =
          'Sesi fokus selesai! +$_focusRewardPoints pts bersama Mini Fox';
      final user = ref.read(authProvider).user;
      if (user != null) {
        final newPoints = user.totalPoints + _focusRewardPoints;
        final newLevel = _calculateLevel(newPoints);
        final leveledUp = newLevel > user.level;
        ref.read(authProvider.notifier).updatePointsAndLevel(
              totalPoints: newPoints,
              level: newLevel,
            );
        try {
          final localStorage = ref.read(localStorageServiceProvider);
          final secure = ref.read(secureTokenStorageProvider);
          final cached = localStorage.getUser() ?? await secure.getUserJson();
          if (cached != null) {
            cached['totalPoints'] = newPoints;
            cached['level'] = newLevel;
            await localStorage.saveUser(cached);
            await secure.saveUserJson(cached);
          }
        } catch (_) {
          // Ignore storage error
        }
        if (leveledUp) {
          banner =
              'Fokus selesai! Level Up ke Lv.$newLevel (+$_focusRewardPoints pts)';
        }
      }

      final nextPhase = (newSessions % 4 == 0)
          ? FocusPhase.longBreak
          : FocusPhase.shortBreak;
      final nextSecs = _durationSecondsFor(nextPhase);

      state = state.copyWith(
        phase: nextPhase,
        isRunning: false,
        totalSeconds: nextSecs,
        remainingSeconds: nextSecs,
        completedSessionsToday: newSessions,
        totalFocusMinutesToday: newMinutes,
        bannerMessage: banner,
      );
    } else {
      unawaited(
        ref
            .read(notificationServiceProvider)
            .showFocusCompleteNotification(isBreakFinished: true),
      );

      final nextSecs = _durationSecondsFor(FocusPhase.focus);
      state = state.copyWith(
        phase: FocusPhase.focus,
        isRunning: false,
        totalSeconds: nextSecs,
        remainingSeconds: nextSecs,
        bannerMessage:
            'Istirahat selesai! Siap lanjut sesi fokus berikutnya?',
      );
    }
  }
}

final focusProvider = NotifierProvider<FocusNotifier, FocusState>(
  FocusNotifier.new,
);
