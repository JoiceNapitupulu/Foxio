import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/entities/habit_entity.dart';

class HabitItemCard extends StatelessWidget {
  final HabitEntity habit;
  final VoidCallback onToggleToday;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const HabitItemCard({
    super.key,
    required this.habit,
    required this.onToggleToday,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final bool done = habit.isCompletedToday;
    final String streakText = habit.currentStreak > 0
        ? '${habit.currentStreak} ${habit.frequency.streakUnit} streak'
        : 'Mulai streak!';

    return Card(
      shape: done
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: AppColors.secondary.withValues(alpha: 0.45),
                width: 1.2,
              ),
            )
          : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 13, 8, 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Circular Habit Check Toggle (Muted Sage Green when done)
              Semantics(
                button: true,
                label: 'Tandai habit ${habit.title}',
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onToggleToday,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: done ? AppColors.secondary : AppColors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: done ? AppColors.secondary : AppColors.border,
                          width: 1.8,
                        ),
                      ),
                      child: done
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 18,
                            )
                          : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Title & Streak Metadata Chips
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 15.5,
                            color: done
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // Frequency Chip (Harian / Mingguan)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.repeat_rounded,
                                size: 12,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                habit.frequency.label,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11.5,
                                    ),
                              ),
                            ],
                          ),
                        ),

                        // Warm Honey Streak Pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: habit.currentStreak > 0
                                ? AppColors.streakLight
                                : AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.local_fire_department_rounded,
                                size: 13.5,
                                color: habit.currentStreak > 0
                                    ? AppColors.streak
                                    : AppColors.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                streakText,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: habit.currentStreak > 0
                                          ? AppColors.textPrimary
                                          : AppColors.textSecondary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11.5,
                                    ),
                              ),
                            ],
                          ),
                        ),

                        if (habit.longestStreak > habit.currentStreak)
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
                              'Rekor ${habit.longestStreak}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
                                  ),
                            ),
                          ),

                        if (!done)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.secondaryLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '+15 pts',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11,
                                  ),
                            ),
                          ),

                        if (!habit.isSynced)
                          const Tooltip(
                            message: 'Belum tersinkron ke server',
                            child: Icon(
                              Icons.cloud_off_rounded,
                              size: 14,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              IconButton(
                onPressed: onDelete,
                tooltip: 'Hapus habit',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
