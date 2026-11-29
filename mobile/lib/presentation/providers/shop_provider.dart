import 'dart:async';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/local_storage_service.dart';
import '../../domain/entities/shop_models.dart';
import 'auth_provider.dart';
import 'focus_provider.dart';
import 'habit_provider.dart';
import 'todo_provider.dart';

class ShopState {
  final int spentPoints;
  final Set<String> unlockedIds;
  final String? equippedId;

  const ShopState({
    this.spentPoints = 0,
    this.unlockedIds = const {},
    this.equippedId,
  });

  FoxAccessory? get equippedAccessory => FoxShopCatalog.findById(equippedId);

  String? get equippedAssetPath => equippedAccessory?.assetPath;

  bool isUnlocked(String id) => unlockedIds.contains(id);

  bool isEquipped(String id) => equippedId == id;

  int availablePoints(int totalEarnedPoints) =>
      math.max(0, totalEarnedPoints - spentPoints);

  ShopState copyWith({
    int? spentPoints,
    Set<String>? unlockedIds,
    String? equippedId,
    bool clearEquipped = false,
  }) {
    return ShopState(
      spentPoints: spentPoints ?? this.spentPoints,
      unlockedIds: unlockedIds ?? this.unlockedIds,
      equippedId: clearEquipped ? null : (equippedId ?? this.equippedId),
    );
  }
}

class ShopNotifier extends Notifier<ShopState> {
  @override
  ShopState build() {
    final storage = ref.read(localStorageServiceProvider);
    final saved = storage.getShopState();
    return ShopState(
      spentPoints: saved.spentPoints,
      unlockedIds: saved.unlockedIds.toSet(),
      equippedId: saved.equippedId,
    );
  }

  Future<void> _persist() async {
    final storage = ref.read(localStorageServiceProvider);
    await storage.saveShopState(
      spentPoints: state.spentPoints,
      unlockedIds: state.unlockedIds.toList(),
      equippedId: state.equippedId,
    );
  }

  /// Membeli aksesoris memakai poin yang tersedia (tanpa menurunkan XP/Level)
  /// lalu otomatis memakainya di Mini Fox.
  Future<bool> buyAccessory(FoxAccessory accessory) async {
    if (state.isUnlocked(accessory.id)) {
      await toggleEquip(accessory.id);
      return true;
    }

    final totalEarned = ref.read(authProvider).user?.totalPoints ?? 0;
    final available = state.availablePoints(totalEarned);
    if (available < accessory.price) {
      return false;
    }

    final nextUnlocked = {...state.unlockedIds, accessory.id};
    state = state.copyWith(
      spentPoints: state.spentPoints + accessory.price,
      unlockedIds: nextUnlocked,
      equippedId: accessory.id,
    );
    unawaited(_persist());
    return true;
  }

  /// Memasang atau melepas aksesoris yang sudah terbuka.
  Future<void> toggleEquip(String accessoryId) async {
    if (!state.isUnlocked(accessoryId)) return;
    if (state.equippedId == accessoryId) {
      state = state.copyWith(clearEquipped: true);
    } else {
      state = state.copyWith(equippedId: accessoryId);
    }
    unawaited(_persist());
  }

  /// Melepas seluruh aksesoris untuk kembali ke Mini Fox polos.
  Future<void> unequipAll() async {
    if (state.equippedId == null) return;
    state = state.copyWith(clearEquipped: true);
    unawaited(_persist());
  }
}

final shopProvider = NotifierProvider<ShopNotifier, ShopState>(
  ShopNotifier.new,
);

/// Menghitung progres seluruh 7 Achievement Badges secara real-time.
final achievementsProvider = Provider<List<AchievementBadge>>((ref) {
  final authState = ref.watch(authProvider);
  final todoState = ref.watch(todoProvider);
  final habitState = ref.watch(habitProvider);
  final focusState = ref.watch(focusProvider);
  final shopState = ref.watch(shopProvider);

  final completedTasks = todoState.completedCount;
  var maxStreak = habitState.bestActiveStreak;
  for (final habit in habitState.habits) {
    if (habit.longestStreak > maxStreak) {
      maxStreak = habit.longestStreak;
    }
  }
  final focusSessions = focusState.completedSessionsToday;
  final level = authState.user?.level ?? 1;
  final unlockedAccessories = shopState.unlockedIds.length;

  return [
    AchievementBadge(
      id: 'first_task',
      title: 'Langkah Pertama',
      description: 'Selesaikan tugas pertamamu bersama Mini Fox.',
      requirementLabel: '1 tugas selesai',
      current: completedTasks,
      target: 1,
      iconName: 'check',
    ),
    AchievementBadge(
      id: 'task_master',
      title: 'Penakluk To-Do',
      description: 'Tuntaskan 10 tugas untuk menjaga ritme produktivitas.',
      requirementLabel: '10 tugas selesai',
      current: completedTasks,
      target: 10,
      iconName: 'task_alt',
    ),
    AchievementBadge(
      id: 'streak_3',
      title: 'Api Konsisten',
      description: 'Pertahankan streak kebiasaan baik selama 3 hari.',
      requirementLabel: 'Streak 3 hari',
      current: maxStreak,
      target: 3,
      iconName: 'flame',
    ),
    AchievementBadge(
      id: 'streak_7',
      title: 'Pekan Produktif',
      description: 'Raih streak 7 hari berturut-turut di salah satu habit.',
      requirementLabel: 'Streak 7 hari',
      current: maxStreak,
      target: 7,
      iconName: 'trophy',
    ),
    AchievementBadge(
      id: 'focus_3',
      title: 'Penjaga Fokus',
      description: 'Selesaikan 3 sesi Focus Timer dalam sehari.',
      requirementLabel: '3 sesi fokus',
      current: focusSessions,
      target: 3,
      iconName: 'timer',
    ),
    AchievementBadge(
      id: 'level_3',
      title: 'Partner Andal',
      description: 'Naik ke Level 3 dari akumulasi XP tugas dan habit.',
      requirementLabel: 'Level 3',
      current: level,
      target: 3,
      iconName: 'star',
    ),
    AchievementBadge(
      id: 'collector_2',
      title: 'Kolektor Mini Fox',
      description: 'Buka minimal 2 aksesoris Mini Fox di Toko Aksesoris.',
      requirementLabel: '2 aksesoris terbuka',
      current: unlockedAccessories,
      target: 2,
      iconName: 'shopping_bag',
    ),
  ];
});
