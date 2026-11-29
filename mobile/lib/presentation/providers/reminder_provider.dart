import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/notification_service.dart';
import '../../data/local/local_storage_service.dart';
import 'todo_provider.dart';

class ReminderSettingsState {
  final bool dailyReminderEnabled;
  final int dailyHour;
  final int dailyMinute;
  final bool todoDeadlineReminderEnabled;
  final bool isBusy;

  const ReminderSettingsState({
    this.dailyReminderEnabled = false,
    this.dailyHour = 20,
    this.dailyMinute = 0,
    this.todoDeadlineReminderEnabled = true,
    this.isBusy = false,
  });

  String get formattedTime {
    final h = dailyHour.toString().padLeft(2, '0');
    final m = dailyMinute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  ReminderSettingsState copyWith({
    bool? dailyReminderEnabled,
    int? dailyHour,
    int? dailyMinute,
    bool? todoDeadlineReminderEnabled,
    bool? isBusy,
  }) {
    return ReminderSettingsState(
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      dailyHour: dailyHour ?? this.dailyHour,
      dailyMinute: dailyMinute ?? this.dailyMinute,
      todoDeadlineReminderEnabled:
          todoDeadlineReminderEnabled ?? this.todoDeadlineReminderEnabled,
      isBusy: isBusy ?? this.isBusy,
    );
  }

  Map<String, dynamic> toJson() => {
        'dailyReminderEnabled': dailyReminderEnabled,
        'dailyHour': dailyHour,
        'dailyMinute': dailyMinute,
        'todoDeadlineReminderEnabled': todoDeadlineReminderEnabled,
      };
}

class ReminderNotifier extends Notifier<ReminderSettingsState> {
  @override
  ReminderSettingsState build() {
    final saved = ref.read(localStorageServiceProvider).getReminderSettings();
    if (saved.isEmpty) {
      return const ReminderSettingsState();
    }
    return ReminderSettingsState(
      dailyReminderEnabled: saved['dailyReminderEnabled'] as bool? ?? false,
      dailyHour: (saved['dailyHour'] as num?)?.toInt() ?? 20,
      dailyMinute: (saved['dailyMinute'] as num?)?.toInt() ?? 0,
      todoDeadlineReminderEnabled:
          saved['todoDeadlineReminderEnabled'] as bool? ?? true,
    );
  }

  Future<void> _persist(ReminderSettingsState next) async {
    await ref
        .read(localStorageServiceProvider)
        .saveReminderSettings(next.toJson());
  }

  Future<void> toggleDailyReminder(bool enabled) async {
    state = state.copyWith(isBusy: true);
    final notif = ref.read(notificationServiceProvider);

    if (enabled) {
      await notif.requestPermission();
      await notif.scheduleDailyHabitReminder(
        hour: state.dailyHour,
        minute: state.dailyMinute,
      );
    } else {
      await notif.cancelDailyHabitReminder();
    }

    final next = state.copyWith(
      dailyReminderEnabled: enabled,
      isBusy: false,
    );
    state = next;
    await _persist(next);
  }

  Future<void> updateDailyTime(int hour, int minute) async {
    state = state.copyWith(isBusy: true);
    final notif = ref.read(notificationServiceProvider);

    if (state.dailyReminderEnabled) {
      await notif.scheduleDailyHabitReminder(hour: hour, minute: minute);
    }

    final next = state.copyWith(
      dailyHour: hour,
      dailyMinute: minute,
      isBusy: false,
    );
    state = next;
    await _persist(next);
  }

  Future<void> toggleTodoDeadlineReminder(bool enabled) async {
    state = state.copyWith(isBusy: true);
    final notif = ref.read(notificationServiceProvider);

    if (enabled) {
      await notif.requestPermission();
    }

    final todos = ref.read(todoProvider).todos;
    for (final todo in todos) {
      if (enabled) {
        await notif.scheduleTodoDeadlineReminder(todo);
      } else {
        await notif.cancelTodoDeadlineReminder(todo.id);
      }
    }

    final next = state.copyWith(
      todoDeadlineReminderEnabled: enabled,
      isBusy: false,
    );
    state = next;
    await _persist(next);
  }

  Future<bool> sendTestNotification() async {
    state = state.copyWith(isBusy: true);
    final notif = ref.read(notificationServiceProvider);
    await notif.requestPermission();
    final sent = await notif.showTestNotification();
    state = state.copyWith(isBusy: false);
    return sent;
  }
}

final reminderProvider =
    NotifierProvider<ReminderNotifier, ReminderSettingsState>(
  ReminderNotifier.new,
);
