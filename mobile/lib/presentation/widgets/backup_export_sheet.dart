import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/backup_export_builder.dart';
import '../../core/utils/file_exporter.dart';
import '../providers/auth_provider.dart';
import '../providers/focus_provider.dart';
import '../providers/habit_provider.dart';
import '../providers/shop_provider.dart';
import '../providers/todo_provider.dart';

class BackupExportSheet extends ConsumerStatefulWidget {
  const BackupExportSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const BackupExportSheet(),
    );
  }

  @override
  ConsumerState<BackupExportSheet> createState() => _BackupExportSheetState();
}

class _BackupExportSheetState extends ConsumerState<BackupExportSheet> {
  int _selectedFormat = 0; // 0 = JSON Backup, 1 = Rekap Teks
  bool _isLoadingServer = false;
  bool _isSaving = false;
  Map<String, dynamic>? _serverExport;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadServerBackup);
  }

  Future<void> _loadServerBackup() async {
    final user = ref.read(authProvider).user;
    if (user == null) return;
    setState(() => _isLoadingServer = true);
    final serverData = await ref.read(authProvider.notifier).fetchServerExport();
    if (!mounted) return;
    setState(() {
      _serverExport = serverData;
      _isLoadingServer = false;
    });
  }

  String _buildCurrentContent() {
    final user = ref.read(authProvider).user;
    final todos = ref.read(todoProvider).todos;
    final habits = ref.read(habitProvider).habits;
    final focusState = ref.read(focusProvider);
    final shopState = ref.read(shopProvider);
    final badges = ref.read(achievementsProvider);

    if (_selectedFormat == 0) {
      return BackupExportBuilder.buildJsonBackup(
        user: user,
        todos: todos,
        habits: habits,
        focusState: focusState,
        shopState: shopState,
        badges: badges,
        serverExport: _serverExport,
      );
    }

    return BackupExportBuilder.buildTextSummary(
      user: user,
      todos: todos,
      habits: habits,
      focusState: focusState,
      shopState: shopState,
      badges: badges,
    );
  }

  Future<void> _copyData(String content) async {
    await Clipboard.setData(ClipboardData(text: content));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data berhasil disalin ke clipboard!'),
        backgroundColor: AppColors.secondary,
      ),
    );
  }

  Future<void> _downloadFile(String content) async {
    setState(() => _isSaving = true);
    final isJson = _selectedFormat == 0;
    final fileName = BackupExportBuilder.buildFileName(isJson: isJson);
    try {
      final savedLocation = await saveTextFile(
        fileName: fileName,
        content: content,
        mimeType: isJson ? 'application/json' : 'text/plain',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedLocation != null
                ? 'Berhasil menyimpan: $savedLocation'
                : 'File siap — silakan gunakan Salin Data di perangkat ini.',
          ),
          backgroundColor:
              savedLocation != null ? AppColors.secondary : AppColors.primary,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal menulis file langsung. Gunakan tombol Salin Data sebagai alternatif.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final todoState = ref.watch(todoProvider);
    final habitState = ref.watch(habitProvider);
    final focusState = ref.watch(focusProvider);
    final shopState = ref.watch(shopProvider);
    final badges = ref.watch(achievementsProvider);

    final activeTodosCount = todoState.todos.where((t) => !t.isDeleted).length;
    final activeHabitsCount =
        habitState.habits.where((h) => !h.isDeleted).length;
    final unlockedBadgesCount = badges.where((b) => b.isUnlocked).length;

    final content = _selectedFormat == 0
        ? BackupExportBuilder.buildJsonBackup(
            user: user,
            todos: todoState.todos,
            habits: habitState.habits,
            focusState: focusState,
            shopState: shopState,
            badges: badges,
            serverExport: _serverExport,
          )
        : BackupExportBuilder.buildTextSummary(
            user: user,
            todos: todoState.todos,
            habits: habitState.habits,
            focusState: focusState,
            shopState: shopState,
            badges: badges,
          );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: SingleChildScrollView(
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
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.download_for_offline_outlined,
                      color: AppColors.secondary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Export & Backup Data',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Simpan arsip tugas, habit, fokus, & badges',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _serverExport != null
                          ? AppColors.secondaryLight
                          : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isLoadingServer)
                          const SizedBox(
                            width: 10,
                            height: 10,
                            child: CircularProgressIndicator(strokeWidth: 1.5),
                          )
                        else
                          Icon(
                            _serverExport != null
                                ? Icons.cloud_done_outlined
                                : Icons.smartphone_rounded,
                            size: 13,
                            color: _serverExport != null
                                ? AppColors.secondary
                                : AppColors.textSecondary,
                          ),
                        const SizedBox(width: 4),
                        Text(
                          _serverExport != null ? 'Sinkron Server' : 'Data Lokal',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: _serverExport != null
                                ? AppColors.secondary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SummaryChip(label: '$activeTodosCount Tugas'),
                  _SummaryChip(label: '$activeHabitsCount Habit'),
                  _SummaryChip(
                    label: '$unlockedBadgesCount/${badges.length} Badges',
                  ),
                  _SummaryChip(
                    label: '${shopState.unlockedIds.length} Aksesoris',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _FormatButton(
                        label: 'Backup JSON',
                        selected: _selectedFormat == 0,
                        onTap: () => setState(() => _selectedFormat = 0),
                      ),
                    ),
                    Expanded(
                      child: _FormatButton(
                        label: 'Rekap Aktivitas',
                        selected: _selectedFormat == 1,
                        onTap: () => setState(() => _selectedFormat = 1),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                height: 185,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    content,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                      color: AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _copyData(_buildCurrentContent()),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Salin Data'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isSaving
                          ? null
                          : () => _downloadFile(_buildCurrentContent()),
                      icon: _isSaving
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
                          : const Icon(Icons.download_rounded, size: 18),
                      label: const Text('Unduh File'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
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

class _SummaryChip extends StatelessWidget {
  final String label;

  const _SummaryChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _FormatButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FormatButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
