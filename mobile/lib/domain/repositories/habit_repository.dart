import '../entities/habit_entity.dart';

class LogHabitResult {
  final HabitEntity habit;
  final int pointsEarned;
  final int totalPoints;
  final int level;
  final bool leveledUp;

  const LogHabitResult({
    required this.habit,
    required this.pointsEarned,
    required this.totalPoints,
    required this.level,
    required this.leveledUp,
  });
}

abstract class HabitRepository {
  Future<List<HabitEntity>> getHabits();

  Future<HabitEntity> createHabit({
    required String title,
    required HabitFrequency frequency,
  });

  Future<HabitEntity> updateHabit({
    required String id,
    required String title,
    required HabitFrequency frequency,
  });

  Future<LogHabitResult> toggleLogToday({required HabitEntity habit});

  Future<void> deleteHabit(String id);
}
