import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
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
}

final habitLocalDataSourceProvider = Provider<HabitLocalDataSource>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return HabitLocalDataSource(storage);
});
