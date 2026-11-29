import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/stats_models.dart';
import '../../domain/entities/habit_entity.dart';

class WeeklyActivityChart extends StatelessWidget {
  final List<DailyStatModel> days;

  const WeeklyActivityChart({
    super.key,
    required this.days,
  });

  static const List<String> _weekdayLabels = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  List<DailyStatModel> _resolvedDays() {
    if (days.isNotEmpty) return days;

    final nowUtc = DateTime.now().toUtc();
    final start = DateTime.utc(nowUtc.year, nowUtc.month, nowUtc.day)
        .subtract(const Duration(days: 6));
    return List.generate(7, (i) {
      return DailyStatModel(
        date: HabitEntity.todayDateKey(start.add(Duration(days: i))),
      );
    });
  }

  String _dayLabelFor(String dateKey) {
    final parsed = DateTime.tryParse(dateKey);
    if (parsed == null) return '-';
    return _weekdayLabels[(parsed.weekday - 1).clamp(0, 6)];
  }

  @override
  Widget build(BuildContext context) {
    final items = _resolvedDays();
    final todayKey = HabitEntity.todayDateKey();
    final maxTotal = math.max(
      4,
      items.map((d) => d.total).fold<int>(0, math.max),
    );
    const double maxBarHeight = 108;

    return Column(
      children: [
        SizedBox(
          height: 158,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: items.map((day) {
              final bool isToday = day.date == todayKey;
              final double todoHeight =
                  (day.todosCompleted / maxTotal) * maxBarHeight;
              final double habitHeight =
                  (day.habitsCompleted / maxTotal) * maxBarHeight;

              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${day.total}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: day.total > 0
                                ? AppColors.textPrimary
                                : AppColors.textMuted,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 24,
                      height: maxBarHeight,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (habitHeight > 0)
                              Container(
                                width: 24,
                                height: habitHeight.clamp(4.0, maxBarHeight),
                                color: AppColors.secondary,
                              ),
                            if (todoHeight > 0)
                              Container(
                                width: 24,
                                height: todoHeight.clamp(4.0, maxBarHeight),
                                color: AppColors.primary,
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: isToday
                          ? BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            )
                          : null,
                      child: Text(
                        _dayLabelFor(day.date),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isToday
                                  ? AppColors.primaryDark
                                  : AppColors.textSecondary,
                              fontWeight:
                                  isToday ? FontWeight.w700 : FontWeight.w500,
                              fontSize: 11.5,
                            ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const _LegendDot(color: AppColors.primary, label: 'Tasks'),
            const SizedBox(width: 18),
            const _LegendDot(color: AppColors.secondary, label: 'Habits'),
          ],
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
        ),
      ],
    );
  }
}
