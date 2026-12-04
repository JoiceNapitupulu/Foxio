import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/todo_entity.dart';
import '../../providers/focus_provider.dart';
import '../../providers/shop_provider.dart';
import '../../providers/todo_provider.dart';

class FocusScreen extends ConsumerWidget {
  const FocusScreen({super.key});

  Future<void> _showEditDurationDialog(
    BuildContext context,
    WidgetRef ref,
    FocusState state,
  ) async {
    final result = await showDialog<
        ({int focus, int shortBreak, int longBreak})>(
      context: context,
      builder: (_) => _DurationEditorDialog(
        initialFocus: state.focusDurationMinutes,
        initialShortBreak: state.shortBreakMinutes,
        initialLongBreak: state.longBreakMinutes,
      ),
    );

    if (result != null) {
      ref.read(focusProvider.notifier).setCustomDurations(
            focusMinutes: result.focus,
            shortBreakMinutes: result.shortBreak,
            longBreakMinutes: result.longBreak,
          );
    }
  }

  Future<void> _showTaskPicker(
    BuildContext context,
    WidgetRef ref,
    List<TodoEntity> activeTodos,
    String? selectedId,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Pilih Tugas untuk Sesi Fokus',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 12),
                if (activeTodos.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Belum ada tugas aktif. Kamu tetap bisa menjalankan sesi fokus bebas!',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: activeTodos.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final todo = activeTodos[index];
                        final isSelected = todo.id == selectedId;
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            ref.read(focusProvider.notifier).selectTask(
                                  id: todo.id,
                                  title: todo.title,
                                );
                            Navigator.of(sheetContext).pop();
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryLight
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.borderSubtle,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isSelected
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  size: 18,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textMuted,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        todo.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14.5,
                                            ),
                                      ),
                                      Text(
                                        '${todo.category} · Prioritas ${todo.priority.label}',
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
                        );
                      },
                    ),
                  ),
                if (selectedId != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () {
                      ref.read(focusProvider.notifier).selectTask();
                      Navigator.of(sheetContext).pop();
                    },
                    child: const Text('Lepas Pilihan Tugas'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final focusState = ref.watch(focusProvider);
    final focusNotifier = ref.read(focusProvider.notifier);
    final shopState = ref.watch(shopProvider);
    final activeTodos = ref
        .watch(todoProvider)
        .todos
        .where((t) => !t.isCompleted && !t.isDeleted)
        .toList();

    final bool isFocusPhase = focusState.phase == FocusPhase.focus;
    final Color ringColor =
        isFocusPhase ? AppColors.primary : AppColors.secondary;
    final Color ringBgColor =
        isFocusPhase ? AppColors.primaryLight : AppColors.secondaryLight;

    final String mascotAsset = focusState.bannerMessage != null
        ? AppAssets.foxExcited
        : (isFocusPhase
            ? (shopState.equippedAssetPath ?? AppAssets.foxIdle)
            : AppAssets.foxSleepy);

    final String primaryButtonLabel = focusState.isRunning
        ? 'Jeda'
        : (isFocusPhase ? 'Mulai Fokus' : 'Mulai Istirahat');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Focus Timer'),
        actions: [
          IconButton(
            tooltip: 'Atur durasi timer',
            onPressed: () =>
                _showEditDurationDialog(context, ref, focusState),
            icon: const Icon(
              Icons.tune_rounded,
              color: AppColors.textSecondary,
            ),
          ),
          IconButton(
            tooltip: 'Tes Suara Chime',
            onPressed: () async {
              final ok = await focusNotifier.testChime();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Chime lembut diputar!'
                        : 'Audio tidak tersedia di perangkat/browser ini.',
                  ),
                  backgroundColor:
                      ok ? AppColors.secondary : AppColors.textSecondary,
                ),
              );
            },
            icon: const Icon(
              Icons.music_note_rounded,
              color: AppColors.textSecondary,
            ),
          ),
          IconButton(
            tooltip: focusState.soundEnabled
                ? 'Matikan suara chime'
                : 'Nyalakan suara chime',
            onPressed: focusNotifier.toggleSound,
            icon: Icon(
              focusState.soundEnabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              color: focusState.soundEnabled
                  ? AppColors.primary
                  : AppColors.textMuted,
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Phase Switcher
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  children: FocusPhase.values.map((phase) {
                    final selected = focusState.phase == phase;
                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => focusNotifier.switchPhase(phase),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.surface
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            phase.label,
                            textAlign: TextAlign.center,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: selected
                                          ? AppColors.textPrimary
                                          : AppColors.textSecondary,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      fontSize: 12.5,
                                    ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              if (focusState.bannerMessage != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.secondary.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.celebration_rounded,
                        color: AppColors.secondary,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          focusState.bannerMessage!,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                        ),
                      ),
                      InkWell(
                        onTap: focusNotifier.clearBanner,
                        child: const Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Main Circular Timer Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 246,
                        height: 246,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox.expand(
                              child: CircularProgressIndicator(
                                value: focusState.progress,
                                strokeWidth: 10,
                                backgroundColor: ringBgColor,
                                strokeCap: StrokeCap.round,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(ringColor),
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 92,
                                  height: 92,
                                  child: Image.asset(
                                    mascotAsset,
                                    fit: BoxFit.contain,
                                    cacheWidth: 280,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: focusState.isRunning
                                      ? null
                                      : () => _showEditDurationDialog(
                                            context,
                                            ref,
                                            focusState,
                                          ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 2,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          focusState.formattedTime,
                                          style: Theme.of(context)
                                              .textTheme
                                              .displayLarge
                                              ?.copyWith(
                                            fontSize: 34,
                                            fontWeight: FontWeight.w800,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              focusState.isRunning
                                                  ? (isFocusPhase
                                                      ? 'Mini Fox ikut fokus...'
                                                      : 'Istirahat tenang...')
                                                  : '${focusState.phase.label} · Ubah',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                            if (!focusState.isRunning) ...[
                                              const SizedBox(width: 3),
                                              const Icon(
                                                Icons.edit_outlined,
                                                size: 12,
                                                color: AppColors.textMuted,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      if (!focusState.isRunning) ...[
                        const SizedBox(height: 18),
                        if (isFocusPhase)
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ...[15, 25, 45].map((mins) {
                                final selected =
                                    focusState.focusDurationMinutes == mins;
                                return InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () =>
                                      focusNotifier.setFocusMinutes(mins),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppColors.primaryLight
                                          : AppColors.background,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: selected
                                            ? AppColors.primary
                                            : AppColors.border,
                                        width: selected ? 1.4 : 1,
                                      ),
                                    ),
                                    child: Text(
                                      '$mins mnt',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: selected
                                                ? AppColors.primaryDark
                                                : AppColors.textSecondary,
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                );
                              }),
                              Builder(
                                builder: (context) {
                                  final isCustom = ![15, 25, 45]
                                      .contains(focusState.focusDurationMinutes);
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () => _showEditDurationDialog(
                                      context,
                                      ref,
                                      focusState,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isCustom
                                            ? AppColors.primaryLight
                                            : AppColors.background,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: isCustom
                                              ? AppColors.primary
                                              : AppColors.border,
                                          width: isCustom ? 1.4 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.tune_rounded,
                                            size: 14,
                                            color: isCustom
                                                ? AppColors.primaryDark
                                                : AppColors.textSecondary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            isCustom
                                                ? 'Custom (${focusState.focusDurationMinutes} mnt)'
                                                : 'Custom',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: isCustom
                                                      ? AppColors.primaryDark
                                                      : AppColors.textSecondary,
                                                  fontWeight: isCustom
                                                      ? FontWeight.w700
                                                      : FontWeight.w600,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          )
                        else
                          Center(
                            child: OutlinedButton.icon(
                              onPressed: () => _showEditDurationDialog(
                                context,
                                ref,
                                focusState,
                              ),
                              icon: const Icon(Icons.tune_rounded, size: 15),
                              label: Text(
                                'Ubah Durasi (${focusState.phase == FocusPhase.shortBreak ? focusState.shortBreakMinutes : focusState.longBreakMinutes} mnt)',
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.secondary,
                                side: BorderSide(
                                  color: AppColors.secondary
                                      .withValues(alpha: 0.45),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                      ],

                      const SizedBox(height: 22),

                      // Primary Controls Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            tooltip: 'Reset timer',
                            onPressed: focusNotifier.reset,
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.surfaceVariant,
                              padding: const EdgeInsets.all(12),
                            ),
                            icon: const Icon(
                              Icons.refresh_rounded,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 14),
                          ElevatedButton.icon(
                            onPressed: focusNotifier.toggleStartPause,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ringColor,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 26,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: Icon(
                              focusState.isRunning
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 22,
                            ),
                            label: Text(primaryButtonLabel),
                          ),
                          const SizedBox(width: 14),
                          IconButton(
                            tooltip: 'Lewati fase',
                            onPressed: focusNotifier.skipPhase,
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.surfaceVariant,
                              padding: const EdgeInsets.all(12),
                            ),
                            icon: const Icon(
                              Icons.skip_next_rounded,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Linked Task Picker Card
              Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _showTaskPicker(
                    context,
                    ref,
                    activeTodos,
                    focusState.selectedTaskId,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.task_alt_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Fokus mengerjakan:',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                focusState.selectedTaskTitle ??
                                    'Pilih tugas dari daftar Today (opsional)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.copyWith(
                                      fontWeight:
                                          focusState.selectedTaskTitle != null
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                      color:
                                          focusState.selectedTaskTitle != null
                                              ? AppColors.textPrimary
                                              : AppColors.textSecondary,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Today's Focus Summary
              Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Text(
                              '${focusState.completedSessionsToday}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: AppColors.primaryDark,
                                    fontSize: 22,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Sesi Hari Ini',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Text(
                              '${focusState.totalFocusMinutesToday} mnt',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: AppColors.secondary,
                                    fontSize: 22,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Menit Fokus',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DurationEditorDialog extends StatefulWidget {
  final int initialFocus;
  final int initialShortBreak;
  final int initialLongBreak;

  const _DurationEditorDialog({
    required this.initialFocus,
    required this.initialShortBreak,
    required this.initialLongBreak,
  });

  @override
  State<_DurationEditorDialog> createState() => _DurationEditorDialogState();
}

class _DurationEditorDialogState extends State<_DurationEditorDialog> {
  late final TextEditingController _focusCtrl;
  late final TextEditingController _shortCtrl;
  late final TextEditingController _longCtrl;

  @override
  void initState() {
    super.initState();
    _focusCtrl = TextEditingController(text: '${widget.initialFocus}');
    _shortCtrl = TextEditingController(text: '${widget.initialShortBreak}');
    _longCtrl = TextEditingController(text: '${widget.initialLongBreak}');
  }

  @override
  void dispose() {
    _focusCtrl.dispose();
    _shortCtrl.dispose();
    _longCtrl.dispose();
    super.dispose();
  }

  int _readClamped(TextEditingController ctrl, int fallback, int min, int max) {
    final parsed = int.tryParse(ctrl.text.trim()) ?? fallback;
    return parsed.clamp(min, max);
  }

  void _stepValue(
    TextEditingController ctrl,
    int delta,
    int fallback,
    int min,
    int max,
  ) {
    final next = (_readClamped(ctrl, fallback, min, max) + delta).clamp(min, max);
    setState(() {
      ctrl.text = '$next';
    });
  }

  void _resetDefaults() {
    setState(() {
      _focusCtrl.text = '25';
      _shortCtrl.text = '5';
      _longCtrl.text = '15';
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.tune_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Atur Durasi Timer',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Sesuaikan durasi dalam menit untuk setiap fase Pomodoro.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            _DurationInputRow(
              label: 'Fokus',
              hintRange: '1–180 mnt',
              controller: _focusCtrl,
              onDecrement: () => _stepValue(_focusCtrl, -5, 25, 1, 180),
              onIncrement: () => _stepValue(_focusCtrl, 5, 25, 1, 180),
            ),
            const SizedBox(height: 10),
            _DurationInputRow(
              label: 'Istirahat',
              hintRange: '1–60 mnt',
              controller: _shortCtrl,
              onDecrement: () => _stepValue(_shortCtrl, -1, 5, 1, 60),
              onIncrement: () => _stepValue(_shortCtrl, 1, 5, 1, 60),
            ),
            const SizedBox(height: 10),
            _DurationInputRow(
              label: 'Rehat Panjang',
              hintRange: '1–90 mnt',
              controller: _longCtrl,
              onDecrement: () => _stepValue(_longCtrl, -5, 15, 1, 90),
              onIncrement: () => _stepValue(_longCtrl, 5, 15, 1, 90),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _resetDefaults,
          child: const Text('Default'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.of(context).pop((
              focus: _readClamped(_focusCtrl, widget.initialFocus, 1, 180),
              shortBreak:
                  _readClamped(_shortCtrl, widget.initialShortBreak, 1, 60),
              longBreak:
                  _readClamped(_longCtrl, widget.initialLongBreak, 1, 90),
            ));
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _DurationInputRow extends StatelessWidget {
  final String label;
  final String hintRange;
  final TextEditingController controller;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _DurationInputRow({
    required this.label,
    required this.hintRange,
    required this.controller,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  hintRange,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDecrement,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
            color: AppColors.textSecondary,
          ),
          SizedBox(
            width: 52,
            child: TextField(
              controller: controller,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 8,
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: onIncrement,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
