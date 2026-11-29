import '../../domain/entities/habit_entity.dart';

class HabitModel extends HabitEntity {
  const HabitModel({
    required super.id,
    required super.title,
    super.frequency = HabitFrequency.daily,
    super.currentStreak = 0,
    super.longestStreak = 0,
    super.isCompletedToday = false,
    super.lastCompletedDate,
    required super.createdAt,
    required super.updatedAt,
    super.isDeleted = false,
    super.isSynced = true,
  });

  factory HabitModel.fromJson(
    Map<String, dynamic> json, {
    bool? isSyncedOverride,
  }) {
    final now = DateTime.now();
    final todayKey = HabitEntity.todayDateKey(now);
    final createdRaw = json['createdAt']?.toString();
    final updatedRaw = json['updatedAt']?.toString();
    final rawLastDate = json['lastCompletedDate']?.toString();
    bool completedToday = json['isCompletedToday'] as bool? ?? false;
    String? resolvedLastDate =
        (rawLastDate != null && rawLastDate.trim().isNotEmpty)
            ? rawLastDate.trim()
            : null;

    if (completedToday && resolvedLastDate == null) {
      resolvedLastDate = todayKey;
    } else if (resolvedLastDate != null && resolvedLastDate != todayKey) {
      completedToday = false;
    }

    return HabitModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      frequency: HabitFrequency.fromString(json['frequency']?.toString()),
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longestStreak'] as num?)?.toInt() ?? 0,
      isCompletedToday: completedToday,
      lastCompletedDate: resolvedLastDate,
      createdAt: (createdRaw != null ? DateTime.tryParse(createdRaw) : null)
              ?.toLocal() ??
          now,
      updatedAt: (updatedRaw != null ? DateTime.tryParse(updatedRaw) : null)
              ?.toLocal() ??
          now,
      isDeleted: json['isDeleted'] as bool? ?? false,
      isSynced: isSyncedOverride ?? (json['isSynced'] as bool? ?? true),
    );
  }

  factory HabitModel.fromEntity(HabitEntity e) {
    return HabitModel(
      id: e.id,
      title: e.title,
      frequency: e.frequency,
      currentStreak: e.currentStreak,
      longestStreak: e.longestStreak,
      isCompletedToday: e.isCompletedToday,
      lastCompletedDate: e.lastCompletedDate,
      createdAt: e.createdAt,
      updatedAt: e.updatedAt,
      isDeleted: e.isDeleted,
      isSynced: e.isSynced,
    );
  }

  @override
  HabitModel copyWith({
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
    return HabitModel(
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

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'frequency': frequency.apiValue,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'isCompletedToday': isCompletedToday,
      'lastCompletedDate': lastCompletedDate,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      'isDeleted': isDeleted,
      'isSynced': isSynced,
    };
  }
}

class LogHabitResponseModel {
  final String habitId;
  final String date;
  final bool isCompleted;
  final int currentStreak;
  final int longestStreak;
  final int pointsEarned;
  final int totalPoints;
  final int level;
  final bool leveledUp;

  const LogHabitResponseModel({
    required this.habitId,
    required this.date,
    required this.isCompleted,
    required this.currentStreak,
    required this.longestStreak,
    required this.pointsEarned,
    required this.totalPoints,
    required this.level,
    required this.leveledUp,
  });

  factory LogHabitResponseModel.fromJson(Map<String, dynamic> json) {
    return LogHabitResponseModel(
      habitId: (json['habitId'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      isCompleted: json['isCompleted'] as bool? ?? false,
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longestStreak'] as num?)?.toInt() ?? 0,
      pointsEarned: (json['pointsEarned'] as num?)?.toInt() ?? 0,
      totalPoints: (json['totalPoints'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
      leveledUp: json['leveledUp'] as bool? ?? false,
    );
  }
}
