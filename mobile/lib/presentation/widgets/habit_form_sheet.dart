import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/entities/habit_entity.dart';
import '../providers/habit_provider.dart';
import 'cozy_button.dart';
import 'cozy_text_field.dart';

class HabitFormSheet extends ConsumerStatefulWidget {
  final HabitEntity? existingHabit;

  const HabitFormSheet({super.key, this.existingHabit});

  static Future<void> show(
    BuildContext context, {
    HabitEntity? existingHabit,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => HabitFormSheet(existingHabit: existingHabit),
    );
  }

  @override
  ConsumerState<HabitFormSheet> createState() => _HabitFormSheetState();
}

class _HabitFormSheetState extends ConsumerState<HabitFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late HabitFrequency _frequency;
  bool _isSaving = false;

  bool get _isEditing => widget.existingHabit != null;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.existingHabit?.title ?? '');
    _frequency = widget.existingHabit?.frequency ?? HabitFrequency.daily;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    setState(() => _isSaving = true);
    final notifier = ref.read(habitProvider.notifier);

    final bool ok;
    if (_isEditing) {
      ok = await notifier.editHabit(
        id: widget.existingHabit!.id,
        title: _titleController.text,
        frequency: _frequency,
      );
    } else {
      ok = await notifier.addHabit(
        title: _titleController.text,
        frequency: _frequency,
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 24),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isEditing ? 'Edit Habit' : 'Tambah Habit Baru',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 20,
                      color: AppColors.textPrimary,
                    ),
              ),
              const SizedBox(height: 18),

              CozyTextField(
                controller: _titleController,
                label: 'Nama Habit',
                hintText: 'Contoh: Review catatan kuliah 15 menit',
                prefixIcon: Icons.local_fire_department_rounded,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                validator: (val) {
                  final text = val?.trim() ?? '';
                  if (text.isEmpty) {
                    return 'Nama habit wajib diisi';
                  }
                  if (text.length > 150) {
                    return 'Maksimal 150 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),

              Text(
                'Frekuensi',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
              ),
              const SizedBox(height: 8),

              Row(
                children: [
                  Expanded(
                    child: _FrequencyOptionCard(
                      title: 'Harian',
                      subtitle: 'Dilakukan setiap hari',
                      icon: Icons.wb_sunny_outlined,
                      selected: _frequency == HabitFrequency.daily,
                      onTap: () =>
                          setState(() => _frequency = HabitFrequency.daily),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _FrequencyOptionCard(
                      title: 'Mingguan',
                      subtitle: 'Target rutin per minggu',
                      icon: Icons.date_range_rounded,
                      selected: _frequency == HabitFrequency.weekly,
                      onTap: () =>
                          setState(() => _frequency = HabitFrequency.weekly),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              CozyButton(
                label: _isEditing ? 'Simpan Perubahan' : 'Tambah Habit',
                isLoading: _isSaving,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FrequencyOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _FrequencyOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? AppColors.primaryDark : AppColors.textSecondary,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 14.5,
                    color: selected
                        ? AppColors.primaryDark
                        : AppColors.textPrimary,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
