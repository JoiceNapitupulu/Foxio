import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/local/local_storage_service.dart';
import '../../../domain/entities/habit_entity.dart';
import '../../../domain/entities/todo_entity.dart';
import '../../providers/habit_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/todo_provider.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  static const List<String> _weekdays = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  String _dateKey(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _changeMonth(int delta) {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + delta);
    });
  }

  void _jumpToToday() {
    final now = DateTime.now();
    setState(() {
      _focusedMonth = DateTime(now.year, now.month);
      _selectedDate = DateTime(now.year, now.month, now.day);
    });
  }

  @override
  Widget build(BuildContext context) {
    final todoState = ref.watch(todoProvider);
    final habitState = ref.watch(habitProvider);
    ref.watch(syncProvider);
    final cachedLogs = ref.watch(localStorageServiceProvider).getHabitLogs();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayKey = _dateKey(today);
    final todayUtcKey = HabitEntity.todayDateKey(now);

    final Map<String, List<TodoEntity>> todosByDate = {};
    final Set<String> completedTodoDates = {};
    for (final todo in todoState.todos) {
      if (todo.deadline != null) {
        final key = _dateKey(todo.deadline!);
        todosByDate.putIfAbsent(key, () => []).add(todo);
      }
      if (todo.isCompleted) {
        final doneKey = _dateKey(todo.updatedAt);
        completedTodoDates.add(doneKey);
        final list = todosByDate.putIfAbsent(doneKey, () => []);
        if (!list.any((t) => t.id == todo.id)) {
          list.add(todo);
        }
      }
    }

    final Map<String, Set<String>> completedHabitsByDate = {};
    for (final log in cachedLogs) {
      if (log['isCompleted'] == true) {
        final logDate = (log['date'] ?? '').toString();
        final habitId = (log['habitId'] ?? '').toString();
        if (logDate.isNotEmpty && habitId.isNotEmpty) {
          final targetKey = logDate == todayUtcKey ? todayKey : logDate;
          completedHabitsByDate.putIfAbsent(targetKey, () => {}).add(habitId);
        }
      }
    }
    for (final habit in habitState.habits) {
      if (habit.isCompletedToday) {
        completedHabitsByDate.putIfAbsent(todayKey, () => {}).add(habit.id);
      }
    }

    final selectedKey = _dateKey(_selectedDate);
    final selectedTodos = todosByDate[selectedKey] ?? const <TodoEntity>[];
    final selectedCompletedHabitIds =
        completedHabitsByDate[selectedKey] ?? const <String>{};
    final bool isViewingToday = _isSameDay(_selectedDate, today);

    final List<HabitEntity> selectedHabits = isViewingToday
        ? habitState.habits
        : habitState.habits
            .where((h) => selectedCompletedHabitIds.contains(h.id))
            .toList();

    final bool isSelectedProductive =
        completedTodoDates.contains(selectedKey) ||
            selectedCompletedHabitIds.isNotEmpty;

    final int daysInMonth =
        DateUtils.getDaysInMonth(_focusedMonth.year, _focusedMonth.month);
    final int leadingEmpty =
        DateTime(_focusedMonth.year, _focusedMonth.month, 1).weekday - 1;
    final int totalGridCells =
        ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;

    final bool showTodayButton = !_isSameDay(_selectedDate, today) ||
        _focusedMonth.year != today.year ||
        _focusedMonth.month != today.month;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Calendar')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Monthly Calendar Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  child: Column(
                    children: [
                      // Month Switcher Header
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => _changeMonth(-1),
                            tooltip: 'Bulan sebelumnya',
                            icon: const Icon(
                              Icons.chevron_left_rounded,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              DateFormat('MMMM yyyy').format(_focusedMonth),
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontSize: 16.5),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _changeMonth(1),
                            tooltip: 'Bulan berikutnya',
                            icon: const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (showTodayButton)
                            TextButton(
                              onPressed: _jumpToToday,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                backgroundColor: AppColors.primaryLight,
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Hari Ini',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Weekday Labels
                      Row(
                        children: _weekdays.map((day) {
                          return Expanded(
                            child: Center(
                              child: Text(
                                day,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),

                      // Day Cells Grid
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: totalGridCells,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 4,
                          childAspectRatio: 1.0,
                        ),
                        itemBuilder: (context, index) {
                          final dayNum = index - leadingEmpty + 1;
                          if (dayNum < 1 || dayNum > daysInMonth) {
                            return const SizedBox.shrink();
                          }

                          final cellDate = DateTime(
                            _focusedMonth.year,
                            _focusedMonth.month,
                            dayNum,
                          );
                          final key = _dateKey(cellDate);
                          final bool isSelected =
                              _isSameDay(cellDate, _selectedDate);
                          final bool isToday = _isSameDay(cellDate, today);
                          final bool hasHabitDone =
                              (completedHabitsByDate[key]?.isNotEmpty ?? false);
                          final bool hasTodo =
                              (todosByDate[key]?.isNotEmpty ?? false);
                          final bool isProductive =
                              hasHabitDone || completedTodoDates.contains(key);

                          Color bgColor = Colors.transparent;
                          if (isSelected) {
                            bgColor = AppColors.primary;
                          } else if (isProductive) {
                            bgColor = AppColors.secondaryLight;
                          } else if (isToday) {
                            bgColor = AppColors.primaryLight;
                          }

                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () =>
                                setState(() => _selectedDate = cellDate),
                            child: Container(
                              decoration: BoxDecoration(
                                color: bgColor,
                                borderRadius: BorderRadius.circular(12),
                                border: isToday && !isSelected
                                    ? Border.all(
                                        color: AppColors.primary,
                                        width: 1.3,
                                      )
                                    : null,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$dayNum',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: isSelected
                                              ? Colors.white
                                              : (isToday
                                                  ? AppColors.primaryDark
                                                  : AppColors.textPrimary),
                                          fontWeight: isSelected || isToday
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          fontSize: 13.5,
                                        ),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (hasHabitDone)
                                        Container(
                                          width: 5,
                                          height: 5,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? Colors.white
                                                : AppColors.secondary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      if (hasTodo)
                                        Container(
                                          width: 5,
                                          height: 5,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? AppColors.streakLight
                                                : AppColors.streak,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 14),
                      const Divider(),
                      const SizedBox(height: 10),

                      // Legend Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          const _CalendarLegend(
                            color: AppColors.secondary,
                            label: 'Habit selesai',
                          ),
                          const _CalendarLegend(
                            color: AppColors.streak,
                            label: 'Task / Deadline',
                          ),
                          const _CalendarLegend(
                            color: AppColors.secondaryLight,
                            hasBorder: true,
                            label: 'Hari produktif',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Selected Date Header + Productive Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      DateFormat('EEEE, d MMM yyyy').format(_selectedDate),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 16.5,
                            color: AppColors.textPrimary,
                          ),
                    ),
                  ),
                  if (isSelectedProductive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.secondaryLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: 13.5,
                            color: AppColors.secondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Hari Produktif',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 12),

              if (selectedTodos.isEmpty && selectedHabits.isEmpty)
                Card(
                  color: AppColors.surfaceVariant.withValues(alpha: 0.6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 26,
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          width: 96,
                          height: 96,
                          child: Image.asset(
                            AppAssets.foxEmpty,
                            fit: BoxFit.contain,
                            cacheWidth: 300,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Belum ada aktivitas di tanggal ini',
                          style: Theme.of(context).textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Task dengan deadline di tanggal ini atau habit yang selesai akan muncul di sini.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                if (selectedTodos.isNotEmpty) ...[
                  Text(
                    'Tasks (${selectedTodos.length})',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  for (final todo in selectedTodos) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Checkbox(
                              value: todo.isCompleted,
                              onChanged: (_) => ref
                                  .read(todoProvider.notifier)
                                  .toggleComplete(todo),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    todo.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: todo.isCompleted
                                              ? AppColors.textMuted
                                              : AppColors.textPrimary,
                                          decoration: todo.isCompleted
                                              ? TextDecoration.lineThrough
                                              : TextDecoration.none,
                                        ),
                                  ),
                                  if (todo.deadline != null)
                                    Text(
                                      'Deadline ${DateFormat('HH:mm').format(todo.deadline!)}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 8),
                ],
                if (selectedHabits.isNotEmpty) ...[
                  Text(
                    isViewingToday
                        ? 'Habits Hari Ini (${selectedHabits.length})'
                        : 'Habits Selesai (${selectedHabits.length})',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  for (final habit in selectedHabits) ...[
                    finalDoneTile(
                      context,
                      habit: habit,
                      isDone: isViewingToday
                          ? habit.isCompletedToday
                          : selectedCompletedHabitIds.contains(habit.id),
                      canToggle: isViewingToday,
                      onToggle: () => ref
                          .read(habitProvider.notifier)
                          .toggleHabitToday(habit),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget finalDoneTile(
    BuildContext context, {
    required HabitEntity habit,
    required bool isDone,
    required bool canToggle,
    required VoidCallback onToggle,
  }) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: canToggle ? onToggle : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: isDone ? AppColors.secondary : AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDone ? AppColors.secondary : AppColors.border,
                    width: 1.6,
                  ),
                ),
                child: isDone
                    ? const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 16,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.title,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    Text(
                      '${habit.frequency.label} · ${habit.currentStreak} ${habit.frequency.streakUnit} streak',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (isDone)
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
                    'Selesai',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalendarLegend extends StatelessWidget {
  final Color color;
  final String label;
  final bool hasBorder;

  const _CalendarLegend({
    required this.color,
    required this.label,
    this.hasBorder = false,
  });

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
            border: hasBorder
                ? Border.all(color: AppColors.secondary, width: 1)
                : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
        ),
      ],
    );
  }
}
