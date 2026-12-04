import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../domain/entities/habit_entity.dart';
import '../models/habit_model.dart';
import 'local_storage_service.dart';

class HabitLocalDataSource {
  final LocalStorageService _storage;

  HabitLocalDataSource(this._storage);

  Box get _box => _storage.habitsBox;

  List<HabitModel> getActiveHabits() {
    final items = <HabitModel>[];
    for (final raw in _box.values) {
      if (raw is Map) {
        final habit = HabitModel.fromJson(Map<String, dynamic>.from(raw));
        if (!habit.isDeleted) {
          items.add(habit);
        }
      }
    }

    items.sort((a, b) {
      if (a.isCompletedToday != b.isCompletedToday) {
        return a.isCompletedToday ? 1 : -1;
      }
      if (a.currentStreak != b.currentStreak) {
        return b.currentStreak.compareTo(a.currentStreak);
      }
      return b.createdAt.compareTo(a.createdAt);
    });

    return items;
  }

  HabitModel? getById(String id) {
    final raw = _box.get(id);
    if (raw is Map) {
      return HabitModel.fromJson(Map<String, dynamic>.from(raw));
    }
    return null;
  }

  Future<void> saveHabit(HabitModel habit) async {
    await _box.put(habit.id, habit.toJson());
    await _box.flush();
  }

  Future<void> mergeRemoteHabits(List<HabitModel> remoteHabits) async {
    final remoteIds = <String>{};

    for (final remote in remoteHabits) {
      remoteIds.add(remote.id);
      final local = getById(remote.id);
      if (local != null &&
          !local.isSynced &&
          local.updatedAt.isAfter(remote.updatedAt)) {
        continue;
      }
      await _box.put(remote.id, remote.copyWith(isSynced: true).toJson());
    }

    final keysToDelete = <dynamic>[];
    for (final key in _box.keys) {
      final raw = _box.get(key);
      if (raw is Map) {
        final local = HabitModel.fromJson(Map<String, dynamic>.from(raw));
        if (local.isSynced && !remoteIds.contains(local.id)) {
          keysToDelete.add(key);
        }
      }
    }

    if (keysToDelete.isNotEmpty) {
      await _box.deleteAll(keysToDelete);
    }
  }

  List<HabitModel> getUnsyncedHabits() {
    final items = <HabitModel>[];
    for (final raw in _box.values) {
      if (raw is Map) {
        final habit = HabitModel.fromJson(Map<String, dynamic>.from(raw));
        if (!habit.isSynced) {
          items.add(habit);
        }
      }
    }
    return items;
  }

  Future<void> applySyncResult({
    required List<String> pushedIds,
    required List<HabitModel> serverHabits,
    required Set<String> completedTodayHabitIds,
  }) async {
    final todayKey = HabitEntity.todayDateKey();

    for (final id in pushedIds) {
      final local = getById(id);
      if (local != null) {
        if (local.isDeleted) {
          await _box.delete(id);
        } else {
          await _box.put(id, local.copyWith(isSynced: true).toJson());
        }
      }
    }

    for (final remote in serverHabits) {
      if (remote.isDeleted) {
        await _box.delete(remote.id);
        continue;
      }
      final local = getById(remote.id);
      if (local != null &&
          !local.isSynced &&
          local.updatedAt.isAfter(remote.updatedAt)) {
        continue;
      }
      final bool doneToday = completedTodayHabitIds.contains(remote.id) ||
          (local != null &&
              local.lastCompletedDate == todayKey &&
              local.isCompletedToday);

      await _box.put(
        remote.id,
        remote
            .copyWith(
              isCompletedToday: doneToday,
              lastCompletedDate:
                  doneToday ? todayKey : local?.lastCompletedDate,
              isSynced: true,
            )
            .toJson(),
      );
    }
  }
}

final habitLocalDataSourceProvider = Provider<HabitLocalDataSource>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return HabitLocalDataSource(storage);
});
