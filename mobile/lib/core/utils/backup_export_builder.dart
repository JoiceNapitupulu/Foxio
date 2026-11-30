import 'dart:convert';
import '../../domain/entities/habit_entity.dart';
import '../../domain/entities/shop_models.dart';
import '../../domain/entities/todo_entity.dart';
import '../../domain/entities/user_entity.dart';
import '../../presentation/providers/focus_provider.dart';
import '../../presentation/providers/shop_provider.dart';

class BackupExportBuilder {
  BackupExportBuilder._();

  static String _pad2(int value) => value.toString().padLeft(2, '0');

  static String buildFileName({required bool isJson, DateTime? now}) {
    final dt = now ?? DateTime.now();
    final stamp =
        '${dt.year}${_pad2(dt.month)}${_pad2(dt.day)}_${_pad2(dt.hour)}${_pad2(dt.minute)}';
    return isJson ? 'foxio_backup_$stamp.json' : 'foxio_rekap_$stamp.txt';
  }

  static String _formatReadableDateTime(DateTime dt) {
    final local = dt.toLocal();
    return '${local.year}-${_pad2(local.month)}-${_pad2(local.day)} '
        '${_pad2(local.hour)}:${_pad2(local.minute)}';
  }

  static String buildJsonBackup({
    required UserEntity? user,
    required List<TodoEntity> todos,
    required List<HabitEntity> habits,
    required FocusState focusState,
    required ShopState shopState,
    required List<AchievementBadge> badges,
    Map<String, dynamic>? serverExport,
    DateTime? now,
  }) {
    final timestamp = (now ?? DateTime.now()).toUtc();
    final activeTodos = todos.where((t) => !t.isDeleted).toList();
    final activeHabits = habits.where((h) => !h.isDeleted).toList();

    final serverLogsByHabitId = <String, List<dynamic>>{};
    final serverHabits = serverExport?['habits'];
    if (serverHabits is List) {
      for (final rawHabit in serverHabits) {
        if (rawHabit is Map) {
          final id = rawHabit['id']?.toString();
          final logs = rawHabit['logs'];
          if (id != null && logs is List) {
            serverLogsByHabitId[id] = logs;
          }
        }
      }
    }

    final longestStreak = activeHabits.isEmpty
        ? 0
        : activeHabits
            .map((h) => h.longestStreak)
            .reduce((a, b) => a > b ? a : b);

    final totalEarned = user?.totalPoints ?? 0;

    final payload = <String, dynamic>{
      'app': 'Foxio',
      'version': '1.0',
      'exportedAt': timestamp.toIso8601String(),
      'source': serverExport != null ? 'server+local' : 'local',
      'profile': {
        'id': user?.id,
        'email': user?.email,
        'displayName': user?.displayName ?? 'Student',
        'level': user?.level ?? 1,
        'totalPoints': totalEarned,
        'availableShopPoints': shopState.availablePoints(totalEarned),
      },
      'summary': {
        'totalTodos': activeTodos.length,
        'completedTodos': activeTodos.where((t) => t.isCompleted).length,
        'totalHabits': activeHabits.length,
        'longestStreak': longestStreak,
        'focusSessionsToday': focusState.completedSessionsToday,
        'focusMinutesToday': focusState.totalFocusMinutesToday,
        'unlockedBadges': badges.where((b) => b.isUnlocked).length,
        'totalBadges': badges.length,
      },
      'todos': activeTodos
          .map(
            (t) => {
              'id': t.id,
              'title': t.title,
              'description': t.description,
              'category': t.category,
              'priority': t.priority.apiValue,
              'isCompleted': t.isCompleted,
              'deadline': t.deadline?.toIso8601String(),
              'createdAt': t.createdAt.toIso8601String(),
              'updatedAt': t.updatedAt.toIso8601String(),
              'subTasks': t.subTasks
                  .map(
                    (s) => {
                      'id': s.id,
                      'title': s.title,
                      'isCompleted': s.isCompleted,
                    },
                  )
                  .toList(),
            },
          )
          .toList(),
      'habits': activeHabits
          .map(
            (h) => {
              'id': h.id,
              'title': h.title,
              'frequency': h.frequency.apiValue,
              'currentStreak': h.currentStreak,
              'longestStreak': h.longestStreak,
              'isCompletedToday': h.isCompletedToday,
              'lastCompletedDate': h.lastCompletedDate,
              'createdAt': h.createdAt.toIso8601String(),
              'updatedAt': h.updatedAt.toIso8601String(),
              if (serverLogsByHabitId.containsKey(h.id))
                'serverLogs': serverLogsByHabitId[h.id],
            },
          )
          .toList(),
      'focusToday': {
        'completedSessions': focusState.completedSessionsToday,
        'totalMinutes': focusState.totalFocusMinutesToday,
        'defaultDurationMinutes': focusState.focusDurationMinutes,
      },
      'shop': {
        'spentPoints': shopState.spentPoints,
        'unlockedIds': shopState.unlockedIds.toList(),
        'equippedId': shopState.equippedId,
        'equippedName': shopState.equippedAccessory?.name,
      },
      'achievements': badges
          .map(
            (b) => {
              'id': b.id,
              'title': b.title,
              'requirement': b.requirementLabel,
              'current': b.current,
              'target': b.target,
              'isUnlocked': b.isUnlocked,
            },
          )
          .toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static String buildTextSummary({
    required UserEntity? user,
    required List<TodoEntity> todos,
    required List<HabitEntity> habits,
    required FocusState focusState,
    required ShopState shopState,
    required List<AchievementBadge> badges,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    final activeTodos = todos.where((t) => !t.isDeleted).toList();
    final completedTodos = activeTodos.where((t) => t.isCompleted).toList();
    final pendingTodos = activeTodos.where((t) => !t.isCompleted).toList();
    final activeHabits = habits.where((h) => !h.isDeleted).toList();
    final totalEarned = user?.totalPoints ?? 0;
    final availablePts = shopState.availablePoints(totalEarned);
    final unlockedBadges = badges.where((b) => b.isUnlocked).toList();

    final buf = StringBuffer()
      ..writeln('========================================')
      ..writeln('FOXIO - REKAP AKTIVITAS & BACKUP DATA')
      ..writeln('========================================')
      ..writeln('Diekspor pada : ${_formatReadableDateTime(timestamp)}')
      ..writeln('Nama          : ${user?.displayName ?? 'Student'}')
      ..writeln('Email         : ${user?.email ?? '-'}')
      ..writeln('Level & XP    : Level ${user?.level ?? 1} ($totalEarned XP total)')
      ..writeln('Poin Toko     : $availablePts pt tersedia')
      ..writeln()
      ..writeln('--- RINGKASAN PRODUKTIVITAS ---')
      ..writeln('Tugas Selesai : ${completedTodos.length}/${activeTodos.length}')
      ..writeln('Habit Aktif   : ${activeHabits.length}')
      ..writeln(
        'Fokus Hari Ini: ${focusState.completedSessionsToday} sesi (${focusState.totalFocusMinutesToday} menit)',
      )
      ..writeln('Badge Terbuka : ${unlockedBadges.length}/${badges.length}')
      ..writeln(
        'Aksesoris     : ${shopState.unlockedIds.length}/${FoxShopCatalog.items.length} terbuka'
        '${shopState.equippedAccessory != null ? ' (Dipakai: ${shopState.equippedAccessory!.name})' : ''}',
      )
      ..writeln()
      ..writeln('--- DAFTAR TUGAS ---');

    if (activeTodos.isEmpty) {
      buf.writeln('(Belum ada tugas)');
    } else {
      for (final todo in [...pendingTodos, ...completedTodos]) {
        final mark = todo.isCompleted ? '[x]' : '[ ]';
        final deadlineText = todo.deadline != null
            ? ' | Deadline: ${_formatReadableDateTime(todo.deadline!)}'
            : '';
        buf.writeln(
          '$mark ${todo.title} (${todo.category}, Prioritas: ${todo.priority.label}$deadlineText)',
        );
        if (todo.subTasks.isNotEmpty) {
          final doneSub = todo.subTasks.where((s) => s.isCompleted).length;
          buf.writeln('    Checklist: $doneSub/${todo.subTasks.length} langkah');
          for (final sub in todo.subTasks) {
            buf.writeln('    - [${sub.isCompleted ? 'x' : ' '}] ${sub.title}');
          }
        }
      }
    }

    buf
      ..writeln()
      ..writeln('--- DAFTAR HABIT ---');
    if (activeHabits.isEmpty) {
      buf.writeln('(Belum ada habit)');
    } else {
      for (final habit in activeHabits) {
        final todayMark = habit.isCompletedToday ? 'Selesai hari ini' : 'Belum';
        buf.writeln(
          '- ${habit.title} (${habit.frequency.label}) | Streak: ${habit.currentStreak} ${habit.frequency.streakUnit} | Rekor: ${habit.longestStreak} | $todayMark',
        );
      }
    }

    buf
      ..writeln()
      ..writeln('--- ACHIEVEMENT BADGES ---');
    for (final badge in badges) {
      final status = badge.isUnlocked
          ? 'TERBUKA'
          : '${badge.current}/${badge.target}';
      buf.writeln('- ${badge.title}: $status (${badge.requirementLabel})');
    }

    return buf.toString();
  }
}
