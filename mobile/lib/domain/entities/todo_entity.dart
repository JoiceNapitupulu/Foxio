enum TodoPriority {
  low,
  medium,
  high;

  String get apiValue {
    switch (this) {
      case TodoPriority.high:
        return 'High';
      case TodoPriority.low:
        return 'Low';
      case TodoPriority.medium:
        return 'Medium';
    }
  }

  String get label {
    switch (this) {
      case TodoPriority.high:
        return 'Tinggi';
      case TodoPriority.low:
        return 'Rendah';
      case TodoPriority.medium:
        return 'Sedang';
    }
  }

  int get sortRank {
    switch (this) {
      case TodoPriority.high:
        return 0;
      case TodoPriority.medium:
        return 1;
      case TodoPriority.low:
        return 2;
    }
  }

  static TodoPriority fromString(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == 'high' || normalized == 'tinggi') {
      return TodoPriority.high;
    }
    if (normalized == 'low' || normalized == 'rendah') {
      return TodoPriority.low;
    }
    return TodoPriority.medium;
  }
}

class TodoCategories {
  TodoCategories._();

  static const List<String> all = [
    'Kuliah',
    'Organisasi',
    'Pribadi',
    'Umum',
  ];

  static String normalize(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'Umum';
    final trimmed = raw.trim();
    for (final cat in all) {
      if (cat.toLowerCase() == trimmed.toLowerCase()) {
        return cat;
      }
    }
    return trimmed.length > 40 ? trimmed.substring(0, 40) : trimmed;
  }
}

class SubTaskEntity {
  final String id;
  final String title;
  final bool isCompleted;

  const SubTaskEntity({
    required this.id,
    required this.title,
    this.isCompleted = false,
  });

  SubTaskEntity copyWith({
    String? id,
    String? title,
    bool? isCompleted,
  }) {
    return SubTaskEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class TodoEntity {
  final String id;
  final String title;
  final String? description;
  final String category;
  final TodoPriority priority;
  final List<SubTaskEntity> subTasks;
  final bool isCompleted;
  final bool pointsAwarded;
  final DateTime? deadline;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final bool isSynced;

  const TodoEntity({
    required this.id,
    required this.title,
    this.description,
    this.category = 'Umum',
    this.priority = TodoPriority.medium,
    this.subTasks = const [],
    this.isCompleted = false,
    this.pointsAwarded = false,
    this.deadline,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = true,
  });

  int get completedSubTasksCount =>
      subTasks.where((s) => s.isCompleted).length;

  double get subTaskProgress =>
      subTasks.isEmpty ? 0.0 : completedSubTasksCount / subTasks.length;

  TodoEntity copyWith({
    String? id,
    String? title,
    String? description,
    bool clearDescription = false,
    String? category,
    TodoPriority? priority,
    List<SubTaskEntity>? subTasks,
    bool? isCompleted,
    bool? pointsAwarded,
    DateTime? deadline,
    bool clearDeadline = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
    bool? isSynced,
  }) {
    return TodoEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      description:
          clearDescription ? null : (description ?? this.description),
      category: category ?? this.category,
      priority: priority ?? this.priority,
      subTasks: subTasks ?? this.subTasks,
      isCompleted: isCompleted ?? this.isCompleted,
      pointsAwarded: pointsAwarded ?? this.pointsAwarded,
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}

class CompleteTodoResult {
  final TodoEntity todo;
  final int pointsEarned;
  final int totalPoints;
  final int level;
  final bool leveledUp;

  const CompleteTodoResult({
    required this.todo,
    required this.pointsEarned,
    required this.totalPoints,
    required this.level,
    required this.leveledUp,
  });
}
