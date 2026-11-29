class StatsOverviewModel {
  final int totalTodos;
  final int completedTodos;
  final double completionRate;
  final int totalHabits;
  final int activeStreaks;
  final int longestStreak;
  final int level;
  final int totalPoints;

  const StatsOverviewModel({
    this.totalTodos = 0,
    this.completedTodos = 0,
    this.completionRate = 0.0,
    this.totalHabits = 0,
    this.activeStreaks = 0,
    this.longestStreak = 0,
    this.level = 1,
    this.totalPoints = 0,
  });

  factory StatsOverviewModel.fromJson(Map<String, dynamic> json) {
    return StatsOverviewModel(
      totalTodos: (json['totalTodos'] as num?)?.toInt() ?? 0,
      completedTodos: (json['completedTodos'] as num?)?.toInt() ?? 0,
      completionRate: (json['completionRate'] as num?)?.toDouble() ?? 0.0,
      totalHabits: (json['totalHabits'] as num?)?.toInt() ?? 0,
      activeStreaks: (json['activeStreaks'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longestStreak'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
      totalPoints: (json['totalPoints'] as num?)?.toInt() ?? 0,
    );
  }
}

class DailyStatModel {
  final String date; // yyyy-MM-dd
  final int todosCompleted;
  final int habitsCompleted;

  const DailyStatModel({
    required this.date,
    this.todosCompleted = 0,
    this.habitsCompleted = 0,
  });

  int get total => todosCompleted + habitsCompleted;

  factory DailyStatModel.fromJson(Map<String, dynamic> json) {
    return DailyStatModel(
      date: (json['date'] ?? '').toString(),
      todosCompleted: (json['todosCompleted'] as num?)?.toInt() ?? 0,
      habitsCompleted: (json['habitsCompleted'] as num?)?.toInt() ?? 0,
    );
  }
}

class WeeklyStatsModel {
  final List<DailyStatModel> days;
  final int totalCompletedThisWeek;

  const WeeklyStatsModel({
    this.days = const [],
    this.totalCompletedThisWeek = 0,
  });

  factory WeeklyStatsModel.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'] as List<dynamic>? ?? const [];
    return WeeklyStatsModel(
      days: rawDays
          .whereType<Map>()
          .map((e) => DailyStatModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      totalCompletedThisWeek:
          (json['totalCompletedThisWeek'] as num?)?.toInt() ?? 0,
    );
  }
}
