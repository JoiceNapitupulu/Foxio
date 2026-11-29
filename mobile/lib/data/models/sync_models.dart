import 'habit_model.dart';
import 'todo_model.dart';

class HabitLogSyncModel {
  final String habitId;
  final String date; // yyyy-MM-dd
  final bool isCompleted;
  final DateTime loggedAt;

  const HabitLogSyncModel({
    required this.habitId,
    required this.date,
    required this.isCompleted,
    required this.loggedAt,
  });

  factory HabitLogSyncModel.fromJson(Map<String, dynamic> json) {
    final loggedRaw = json['loggedAt']?.toString();
    return HabitLogSyncModel(
      habitId: (json['habitId'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      isCompleted: json['isCompleted'] as bool? ?? false,
      loggedAt: (loggedRaw != null ? DateTime.tryParse(loggedRaw) : null)
              ?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'habitId': habitId,
      'date': date,
      'isCompleted': isCompleted,
      'loggedAt': loggedAt.toUtc().toIso8601String(),
    };
  }
}

class SyncPullResponseModel {
  final List<TodoModel> todos;
  final List<HabitModel> habits;
  final List<HabitLogSyncModel> habitLogs;
  final int totalPoints;
  final int level;
  final DateTime serverTimestamp;

  const SyncPullResponseModel({
    required this.todos,
    required this.habits,
    required this.habitLogs,
    required this.totalPoints,
    required this.level,
    required this.serverTimestamp,
  });

  factory SyncPullResponseModel.fromJson(Map<String, dynamic> json) {
    final rawTodos = json['todos'] as List<dynamic>? ?? const [];
    final rawHabits = json['habits'] as List<dynamic>? ?? const [];
    final rawLogs = json['habitLogs'] as List<dynamic>? ?? const [];
    final tsRaw = json['serverTimestamp']?.toString();

    return SyncPullResponseModel(
      todos: rawTodos
          .whereType<Map>()
          .map(
            (e) => TodoModel.fromJson(
              Map<String, dynamic>.from(e),
              isSyncedOverride: true,
            ),
          )
          .toList(),
      habits: rawHabits
          .whereType<Map>()
          .map(
            (e) => HabitModel.fromJson(
              Map<String, dynamic>.from(e),
              isSyncedOverride: true,
            ),
          )
          .toList(),
      habitLogs: rawLogs
          .whereType<Map>()
          .map((e) => HabitLogSyncModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      totalPoints: (json['totalPoints'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
      serverTimestamp:
          (tsRaw != null ? DateTime.tryParse(tsRaw) : null)?.toUtc() ??
              DateTime.now().toUtc(),
    );
  }
}
