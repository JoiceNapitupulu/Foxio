import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/stats_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/stats_provider.dart';
import '../../providers/sync_provider.dart';
import '../../widgets/weekly_activity_chart.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  Future<void> _handleSync() async {
    final ok = await ref.read(syncProvider.notifier).syncNow();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Data & statistik berhasil disinkronkan!'
              : 'Mode offline: data tersimpan aman di perangkat.',
        ),
        backgroundColor: ok ? AppColors.secondary : AppColors.textSecondary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final statsState = ref.watch(statsProvider);
    final syncState = ref.watch(syncProvider);

    final overview = statsState.overview ??
        StatsOverviewModel(
          level: user?.level ?? 1,
          totalPoints: user?.totalPoints ?? 0,
        );
    final weekly = statsState.weekly ?? const WeeklyStatsModel();

    final int level = math.max(1, overview.level);
    final int totalPoints = math.max(0, overview.totalPoints);
    final int prevThreshold =
        level <= 1 ? 0 : 25 * (level - 1) * (level + 2);
    final int currThreshold = 25 * level * (level + 3);
    final double levelProgress = ((totalPoints - prevThreshold) /
            math.max(1, currThreshold - prevThreshold))
        .clamp(0.0, 1.0);
    final int pointsToNext = math.max(0, (currThreshold + 1) - totalPoints);

    final String lastSyncText = syncState.lastSyncedAt != null
        ? 'Terakhir sinkron: ${DateFormat('d MMM yyyy · HH:mm').format(syncState.lastSyncedAt!.toLocal())}'
        : 'Belum pernah sinkron penuh';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Stats & Growth')),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => ref.read(statsProvider.notifier).loadStats(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Level & Growth Progress Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: AppColors.primaryLight,
                                shape: BoxShape.circle,
                              ),
                              child: Image.asset(
                                level > 1 || totalPoints > 0
                                    ? AppAssets.foxLevelUp
                                    : AppAssets.foxIdle,
                                fit: BoxFit.contain,
                                cacheWidth: 220,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.streakLight,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          'Level $level',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: AppColors.textPrimary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$totalPoints pts',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primaryDark,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '$pointsToNext pts lagi menuju Level ${level + 1}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: levelProgress,
                            minHeight: 10,
                            backgroundColor: AppColors.streakLight,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.streak,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // 2x2 KPI Cards Grid
                Row(
                  children: [
                    Expanded(
                      child: _KpiCard(
                        icon: Icons.task_alt_rounded,
                        iconColor: AppColors.primary,
                        bgColor: AppColors.primaryLight,
                        value:
                            '${overview.completionRate.toStringAsFixed(0)}%',
                        label: 'Completion Rate',
                        sublabel:
                            '${overview.completedTodos}/${overview.totalTodos} tasks',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        icon: Icons.local_fire_department_rounded,
                        iconColor: AppColors.streak,
                        bgColor: AppColors.streakLight,
                        value: '${overview.longestStreak} hari',
                        label: 'Longest Streak',
                        sublabel: 'Rekor habit terbaik',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _KpiCard(
                        icon: Icons.eco_rounded,
                        iconColor: AppColors.secondary,
                        bgColor: AppColors.secondaryLight,
                        value:
                            '${overview.activeStreaks}/${overview.totalHabits}',
                        label: 'Active Streaks',
                        sublabel: 'Habit sedang berjalan',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        icon: Icons.insights_rounded,
                        iconColor: AppColors.info,
                        bgColor: AppColors.surfaceVariant,
                        value: '${weekly.totalCompletedThisWeek}',
                        label: 'Selesai Minggu Ini',
                        sublabel: '7 hari terakhir',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Weekly Stacked Activity Chart Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Aktivitas 7 Hari Terakhir',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontSize: 16),
                            ),
                            if (statsState.isOfflineData)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Data Lokal',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (statsState.isLoading && statsState.weekly == null)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 44),
                            child: Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.primary,
                                ),
                              ),
                            ),
                          )
                        else
                          WeeklyActivityChart(days: weekly.days),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Cloud Sync Status Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.info.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.cloud_sync_rounded,
                            color: AppColors.info,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sinkronisasi Cloud',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                lastSyncText,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: syncState.isSyncing ? null : _handleSync,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                          ),
                          child: syncState.isSyncing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : const Text('Sinkronkan'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final String value;
  final String label;
  final String sublabel;

  const _KpiCard({
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.value,
    required this.label,
    required this.sublabel,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              sublabel,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
