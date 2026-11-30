import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/todo_entity.dart';
import '../../providers/auth_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/shop_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/todo_provider.dart';
import '../../widgets/cozy_error_banner.dart';
import '../../widgets/habit_form_sheet.dart';
import '../../widgets/habit_item_card.dart';
import '../../widgets/minifox_3d_card.dart';
import '../../widgets/todo_form_sheet.dart';
import '../../widgets/todo_item_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedSection = 0; // 0 = Tasks, 1 = Habits
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _emptyTitleFor(TodoFilter filter) {
    switch (filter) {
      case TodoFilter.active:
        return 'Semua task sudah selesai!';
      case TodoFilter.completed:
        return 'Belum ada task yang selesai';
      case TodoFilter.all:
        return 'Belum ada task hari ini';
    }
  }

  String _emptySubtitleFor(TodoFilter filter) {
    switch (filter) {
      case TodoFilter.active:
        return 'Mini Fox bangga sama kamu! Tambah task baru kapan saja.';
      case TodoFilter.completed:
        return 'Centang task yang sudah selesai untuk dapat +10 poin.';
      case TodoFilter.all:
        return 'Ketuk tombol + Task Baru di bawah untuk mulai hari produktifmu.';
    }
  }

  Future<void> _triggerManualSync() async {
    final ok = await ref.read(syncProvider.notifier).syncNow();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Semua task & habit berhasil tersinkron!'
              : 'Belum terhubung ke server, perubahan disimpan offline.',
        ),
        backgroundColor: ok ? AppColors.secondary : AppColors.textSecondary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final isLocalOnly = authState.isLocalOnly;
    final todoState = ref.watch(todoProvider);
    final todoNotifier = ref.read(todoProvider.notifier);
    final habitState = ref.watch(habitProvider);
    final habitNotifier = ref.read(habitProvider.notifier);
    final syncState = ref.watch(syncProvider);
    final shopState = ref.watch(shopProvider);
    final int totalUnsynced = todoState.unsyncedCount + habitState.unsyncedCount;
    final todayLabel = DateFormat('EEEE, d MMM yyyy').format(DateTime.now());
    final filtered = todoState.filteredTodos;

    final bool hasBrokenStreak = habitState.habits.any(
      (h) => h.longestStreak > 0 && h.currentStreak == 0 && !h.isCompletedToday,
    );
    final bool isLateEveningWithPending = DateTime.now().hour >= 21 &&
        (todoState.completedCount < todoState.totalCount ||
            habitState.completedTodayCount < habitState.totalCount);

    final MascotMood activeMood = habitState.mascotMood != MascotMood.idle
        ? habitState.mascotMood
        : (todoState.mascotMood != MascotMood.idle
            ? todoState.mascotMood
            : ((hasBrokenStreak || isLateEveningWithPending)
                ? MascotMood.sleepy
                : MascotMood.idle));
    final String? activeBanner = habitState.mascotMood != MascotMood.idle
        ? habitState.rewardBannerText
        : todoState.rewardBannerText;

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        onPressed: () {
          if (_selectedSection == 0) {
            TodoFormSheet.show(context);
          } else {
            HabitFormSheet.show(context);
          }
        },
        icon: const Icon(Icons.add_rounded),
        label: Text(
          _selectedSection == 0 ? 'Task Baru' : 'Habit Baru',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => Future.wait([
            todoNotifier.loadTodos(),
            habitNotifier.loadHabits(),
          ]),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Greeting + Level/Points Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            todayLabel,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Hi, ${user?.displayName ?? 'Fox Friend'}',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontSize: 24,
                                  color: AppColors.textPrimary,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Compact Cloud Sync Pill (or Offline Local Pill)
                    Tooltip(
                      message: isLocalOnly
                          ? 'Mode Offline Lokal'
                          : (totalUnsynced > 0
                              ? '$totalUnsynced perubahan belum tersinkron'
                              : 'Sinkronkan data'),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: isLocalOnly
                            ? () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Mode Offline Lokal — semua data tersimpan di perangkat ini.',
                                    ),
                                    backgroundColor: AppColors.secondary,
                                  ),
                                );
                              }
                            : (syncState.isSyncing ? null : _triggerManualSync),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isLocalOnly
                                ? AppColors.secondaryLight
                                : (totalUnsynced > 0
                                    ? AppColors.info.withValues(alpha: 0.14)
                                    : AppColors.surface),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isLocalOnly
                                  ? AppColors.secondary.withValues(alpha: 0.45)
                                  : (totalUnsynced > 0
                                      ? AppColors.info.withValues(alpha: 0.45)
                                      : AppColors.border),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isLocalOnly)
                                const Icon(
                                  Icons.offline_pin_outlined,
                                  size: 16,
                                  color: AppColors.secondary,
                                )
                              else if (syncState.isSyncing)
                                const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      AppColors.info,
                                    ),
                                  ),
                                )
                              else
                                Icon(
                                  totalUnsynced > 0
                                      ? Icons.cloud_upload_outlined
                                      : Icons.sync_rounded,
                                  size: 16,
                                  color: totalUnsynced > 0
                                      ? AppColors.info
                                      : AppColors.textSecondary,
                                ),
                              if (!isLocalOnly && totalUnsynced > 0) ...[
                                const SizedBox(width: 4),
                                Text(
                                  '$totalUnsynced',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: AppColors.info,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Warm Honey Level & Points Pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.streakLight,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.streak.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: AppColors.streak,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Lv.${user?.level ?? 1} · ${user?.totalPoints ?? 0} pts',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Interactive 3D Mini Fox Companion Card + Gamification Reactions
                MiniFox3dCard(
                  mood: activeMood,
                  rewardBannerText: activeBanner,
                  completedCount:
                      todoState.completedCount + habitState.completedTodayCount,
                  totalCount: todoState.totalCount + habitState.totalCount,
                  equippedAccessoryAsset: shopState.equippedAssetPath,
                  equippedAccessoryName: shopState.equippedAccessory?.name,
                  onOpenShop: () => context.push('/shop'),
                ),

                const SizedBox(height: 18),

                // Segmented Tasks / Habits Switcher
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SectionTabButton(
                          label:
                              'Tasks (${todoState.completedCount}/${todoState.totalCount})',
                          icon: Icons.check_circle_outline_rounded,
                          selected: _selectedSection == 0,
                          onTap: () => setState(() => _selectedSection = 0),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _SectionTabButton(
                          label:
                              'Habits (${habitState.completedTodayCount}/${habitState.totalCount})',
                          icon: habitState.bestActiveStreak > 0
                              ? Icons.local_fire_department_rounded
                              : Icons.repeat_rounded,
                          iconColor: habitState.bestActiveStreak > 0
                              ? AppColors.streak
                              : null,
                          selected: _selectedSection == 1,
                          onTap: () => setState(() => _selectedSection = 1),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                if (_selectedSection == 0)
                  _buildTasksSection(
                    context,
                    todoState,
                    todoNotifier,
                    filtered,
                  )
                else
                  _buildHabitsSection(context, habitState, habitNotifier),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTasksSection(
    BuildContext context,
    TodoState todoState,
    TodoNotifier todoNotifier,
    List filtered,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header + Unsynced Offline Indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Today's Tasks",
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 17,
                    color: AppColors.textPrimary,
                  ),
            ),
            if (todoState.unsyncedCount > 0)
              _OfflineCountBadge(count: todoState.unsyncedCount),
          ],
        ),

        const SizedBox(height: 12),

        // Cozy Search Bar
        TextField(
          controller: _searchController,
          onChanged: todoNotifier.setSearchQuery,
          decoration: InputDecoration(
            hintText: 'Cari tugas atau kategori...',
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
            suffixIcon: todoState.searchQuery.isNotEmpty
                ? IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: () {
                      _searchController.clear();
                      todoNotifier.setSearchQuery('');
                    },
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textMuted,
                      size: 18,
                    ),
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Filter Chips Row (Semua / Belum Selesai / Selesai)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChipButton(
                label: 'Semua (${todoState.totalCount})',
                selected: todoState.filter == TodoFilter.all,
                onTap: () => todoNotifier.setFilter(TodoFilter.all),
              ),
              const SizedBox(width: 8),
              _FilterChipButton(
                label:
                    'Belum Selesai (${todoState.totalCount - todoState.completedCount})',
                selected: todoState.filter == TodoFilter.active,
                onTap: () => todoNotifier.setFilter(TodoFilter.active),
              ),
              const SizedBox(width: 8),
              _FilterChipButton(
                label: 'Selesai (${todoState.completedCount})',
                selected: todoState.filter == TodoFilter.completed,
                onTap: () => todoNotifier.setFilter(TodoFilter.completed),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // Category Filter Row (Semua Kategori / Kuliah / Organisasi / Pribadi / Umum)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChipButton(
                label: 'Semua Kategori',
                selected: todoState.selectedCategory == null,
                onTap: () => todoNotifier.setCategory(null),
              ),
              for (final cat in TodoCategories.all) ...[
                const SizedBox(width: 8),
                _FilterChipButton(
                  label: cat,
                  selected: todoState.selectedCategory == cat,
                  onTap: () => todoNotifier.setCategory(cat),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        if (todoState.errorMessage != null) ...[
          CozyErrorBanner(message: todoState.errorMessage!),
          const SizedBox(height: 12),
        ],

        if (todoState.isLoading && todoState.todos.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
          )
        else if (filtered.isEmpty)
          _EmptyStateCard(
            title: (todoState.searchQuery.trim().isNotEmpty ||
                    todoState.selectedCategory != null)
                ? 'Tidak ada task yang cocok'
                : _emptyTitleFor(todoState.filter),
            subtitle: (todoState.searchQuery.trim().isNotEmpty ||
                    todoState.selectedCategory != null)
                ? 'Coba ubah kata kunci pencarian atau filter kategori.'
                : _emptySubtitleFor(todoState.filter),
          )
        else
          Column(
            children: [
              for (int i = 0; i < filtered.length; i++) ...[
                TodoItemCard(
                  todo: filtered[i],
                  onToggleComplete: () =>
                      todoNotifier.toggleComplete(filtered[i]),
                  onToggleSubTask: (subId) =>
                      todoNotifier.toggleSubTask(filtered[i], subId),
                  onTap: () => TodoFormSheet.show(
                    context,
                    existingTodo: filtered[i],
                  ),
                  onDelete: () => todoNotifier.deleteTodo(filtered[i].id),
                ),
                if (i < filtered.length - 1) const SizedBox(height: 10),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildHabitsSection(
    BuildContext context,
    HabitState habitState,
    HabitNotifier habitNotifier,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Daily & Weekly Habits',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 17,
                    color: AppColors.textPrimary,
                  ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (habitState.bestActiveStreak > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.streakLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.streak.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_fire_department_rounded,
                          size: 13.5,
                          color: AppColors.streak,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Top ${habitState.bestActiveStreak}',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11.5,
                                  ),
                        ),
                      ],
                    ),
                  ),
                if (habitState.unsyncedCount > 0) ...[
                  if (habitState.bestActiveStreak > 0) const SizedBox(width: 6),
                  _OfflineCountBadge(count: habitState.unsyncedCount),
                ],
              ],
            ),
          ],
        ),

        const SizedBox(height: 14),

        if (habitState.errorMessage != null) ...[
          CozyErrorBanner(message: habitState.errorMessage!),
          const SizedBox(height: 12),
        ],

        if (habitState.isLoading && habitState.habits.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
          )
        else if (habitState.habits.isEmpty)
          const _EmptyStateCard(
            title: 'Belum ada habit rutin',
            subtitle:
                'Bangun kebiasaan kecil setiap hari bersama Mini Fox (+15 pts/hari).',
          )
        else
          Column(
            children: [
              for (int i = 0; i < habitState.habits.length; i++) ...[
                HabitItemCard(
                  habit: habitState.habits[i],
                  onToggleToday: () =>
                      habitNotifier.toggleHabitToday(habitState.habits[i]),
                  onTap: () => HabitFormSheet.show(
                    context,
                    existingHabit: habitState.habits[i],
                  ),
                  onDelete: () =>
                      habitNotifier.deleteHabit(habitState.habits[i].id),
                ),
                if (i < habitState.habits.length - 1)
                  const SizedBox(height: 10),
              ],
            ],
          ),
      ],
    );
  }
}

class _SectionTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color? iconColor;
  final bool selected;
  final VoidCallback onTap;

  const _SectionTabButton({
    required this.label,
    required this.icon,
    this.iconColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedIconColor = iconColor ??
        (selected ? AppColors.primary : AppColors.textSecondary);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.textPrimary.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: resolvedIconColor),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: selected
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 13,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineCountBadge extends StatelessWidget {
  final int count;

  const _OfflineCountBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 13,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 5),
          Text(
            '$count tersimpan offline',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 11.5,
                ),
          ),
        ],
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  final String title;
  final String subtitle;

  const _EmptyStateCard({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surfaceVariant.withValues(alpha: 0.6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Center(
          child: Column(
            children: [
              SizedBox(
                width: 116,
                height: 116,
                child: Image.asset(
                  AppAssets.foxEmpty,
                  fit: BoxFit.contain,
                  cacheWidth: 360,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(fontSize: 13.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.45)
                : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color:
                    selected ? AppColors.primaryDark : AppColors.textSecondary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 12.5,
              ),
        ),
      ),
    );
  }
}
