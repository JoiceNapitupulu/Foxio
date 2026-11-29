enum HabitFrequency {
  daily,
  weekly;

  String get apiValue =>
      this == HabitFrequency.weekly ? 'Weekly' : 'Daily';

  String get label =>
      this == HabitFrequency.weekly ? 'Mingguan' : 'Harian';

  String get streakUnit =>
      this == HabitFrequency.weekly ? 'minggu' : 'hari';

  static HabitFrequency fromString(String? raw) {
    if (raw != null && raw.trim().toLowerCase() == 'weekly') {
      return HabitFrequency.weekly;
    }
    return HabitFrequency.daily;
  }
}

class HabitEntity {
  final String id;
  final String title;
  final HabitFrequency frequency;
  final int currentStreak;
  final int longestStreak;
  final bool isCompletedToday;
  final String? lastCompletedDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final bool isSynced;

  const HabitEntity({
    required this.id,
    required this.title,
    this.frequency = HabitFrequency.daily,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.isCompletedToday = false,
    this.lastCompletedDate,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = true,
  });

  static String todayDateKey([DateTime? now]) {
    final utc = (now ?? DateTime.now()).toUtc();
    final m = utc.month.toString().padLeft(2, '0');
    final d = utc.day.toString().padLeft(2, '0');
    return '${utc.year}-$m-$d';
  }

  HabitEntity copyWith({
    String? id,
    String? title,
    HabitFrequency? frequency,
    int? currentStreak,
    int? longestStreak,
    bool? isCompletedToday,
    String? lastCompletedDate,
    bool clearLastCompletedDate = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
    bool? isSynced,
  }) {
    return HabitEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      frequency: frequency ?? this.frequency,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      isCompletedToday: isCompletedToday ?? this.isCompletedToday,
      lastCompletedDate: clearLastCompletedDate
          ? null
          : (lastCompletedDate ?? this.lastCompletedDate),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}
