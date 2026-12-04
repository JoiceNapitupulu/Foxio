import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/avatar_image_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/reminder_provider.dart';
import '../../providers/server_config_provider.dart';
import '../../providers/shop_provider.dart';
import '../../widgets/backup_export_sheet.dart';
import '../../widgets/change_password_dialog.dart';
import '../../widgets/cozy_button.dart';
import '../../widgets/fox_tutorial_sheet.dart';
import '../../widgets/server_url_dialog.dart';
import '../../widgets/user_avatar.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isPickingImage = false;

  Future<void> _pickCustomPhoto(ImageSource source) async {
    if (_isPickingImage) return;
    setState(() => _isPickingImage = true);

    try {
      final encoded = await AvatarImageHelper.pickAndEncode(source: source);
      if (encoded == null) return;

      final ok = await ref
          .read(authProvider.notifier)
          .updateAvatar(avatarData: encoded);
      if (!mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto profil berhasil diperbarui!'),
            backgroundColor: AppColors.secondary,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memproses gambar. Coba pilih gambar lain.'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isPickingImage = false);
      }
    }
  }

  Future<void> _applyPresetOrReset({
    String? avatarData,
    bool clearAvatar = false,
  }) async {
    final ok = await ref.read(authProvider.notifier).updateAvatar(
          avatarData: avatarData,
          clearAvatar: clearAvatar,
        );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            clearAvatar
                ? 'Foto profil dikembalikan ke default.'
                : 'Avatar Mini Fox diperbarui!',
          ),
          backgroundColor: AppColors.secondary,
        ),
      );
    }
  }

  Future<void> _showAvatarPickerSheet(String? currentAvatar) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final hasCustomOrPreset =
            currentAvatar != null && currentAvatar.isNotEmpty;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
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
                const SizedBox(height: 16),
                Text(
                  'Pilih Foto Profil',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 12),
                _SheetActionTile(
                  icon: Icons.photo_library_outlined,
                  iconColor: AppColors.primary,
                  iconBg: AppColors.primaryLight,
                  title: 'Pilih Foto dari Perangkat',
                  subtitle: kIsWeb
                      ? 'Upload foto dari file browser / komputer'
                      : 'Pilih foto dari galeri HP',
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickCustomPhoto(ImageSource.gallery);
                  },
                ),
                if (!kIsWeb) ...[
                  const SizedBox(height: 10),
                  _SheetActionTile(
                    icon: Icons.camera_alt_outlined,
                    iconColor: AppColors.secondary,
                    iconBg: AppColors.secondaryLight,
                    title: 'Ambil Foto Kamera',
                    subtitle: 'Foto langsung pakai kamera HP',
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _pickCustomPhoto(ImageSource.camera);
                    },
                  ),
                ],
                const SizedBox(height: 18),
                Text(
                  'Atau pilih gaya Mini Fox',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: AvatarImageHelper.presets.map((preset) {
                    final isSelected = currentAvatar == preset.id ||
                        ((currentAvatar == null || currentAvatar.isEmpty) &&
                            preset.id == AvatarImageHelper.presetIdle);
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _applyPresetOrReset(avatarData: preset.id);
                      },
                      child: Column(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.borderSubtle,
                                width: isSelected ? 2.5 : 1.2,
                              ),
                            ),
                            child: Image.asset(
                              preset.asset,
                              fit: BoxFit.contain,
                              cacheWidth: 180,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            preset.label,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: isSelected
                                          ? AppColors.primary
                                          : AppColors.textSecondary,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                if (hasCustomOrPreset) ...[
                  const SizedBox(height: 18),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _applyPresetOrReset(clearAvatar: true);
                    },
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text('Reset ke Foto Default'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickDailyReminderTime(ReminderSettingsState reminder) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: reminder.dailyHour,
        minute: reminder.dailyMinute,
      ),
    );
    if (picked == null || !mounted) return;
    await ref
        .read(reminderProvider.notifier)
        .updateDailyTime(picked.hour, picked.minute);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Jam pengingat harian diatur ke ${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}',
        ),
        backgroundColor: AppColors.secondary,
      ),
    );
  }

  Future<void> _showEditNameDialog(String currentName) async {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController(text: currentName);

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Ubah Nama Panggilan'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              autofocus: true,
              maxLength: 100,
              decoration: const InputDecoration(
                hintText: 'Masukkan nama panggilanmu',
                counterText: '',
              ),
              validator: (val) {
                final text = val?.trim() ?? '';
                if (text.isEmpty) return 'Nama wajib diisi';
                if (text.length > 100) return 'Maksimal 100 karakter';
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(dialogContext).pop(controller.text.trim());
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (newName == null || newName == currentName.trim() || !mounted) return;
    final ok = await ref.read(authProvider.notifier).updateDisplayName(newName);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama panggilan berhasil diperbarui!'),
          backgroundColor: AppColors.secondary,
        ),
      );
    }
  }

  Future<void> _sendTestNotification() async {
    final sent = await ref.read(reminderProvider.notifier).sendTestNotification();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          sent
              ? 'Notifikasi tes berhasil dikirim!'
              : 'Izin notifikasi belum aktif di browser/perangkat ini.',
        ),
        backgroundColor: sent ? AppColors.secondary : AppColors.textSecondary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final reminderState = ref.watch(reminderProvider);
    final reminderNotifier = ref.read(reminderProvider.notifier);
    final serverConfig = ref.watch(serverConfigProvider);
    final shopState = ref.watch(shopProvider);
    final badges = ref.watch(achievementsProvider);
    final user = authState.user;
    final busy = authState.isUpdatingAvatar || _isPickingImage;
    final availablePoints = shopState.availablePoints(user?.totalPoints ?? 0);
    final unlockedBadges = badges.where((b) => b.isUnlocked).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      UserAvatar(
                        avatarData: user?.avatarData,
                        size: 108,
                        isLoading: busy,
                        onTap: () => _showAvatarPickerSheet(user?.avatarData),
                      ),
                      const SizedBox(height: 6),
                      TextButton.icon(
                        onPressed: busy
                            ? null
                            : () => _showAvatarPickerSheet(user?.avatarData),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Ubah Foto'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              user?.displayName ?? 'Student',
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontSize: 22),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            onPressed: user == null
                                ? null
                                : () => _showEditNameDialog(user.displayName),
                            tooltip: 'Ubah nama',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.edit_rounded,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (authState.isLocalOnly)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.offline_pin_outlined,
                                size: 14,
                                color: AppColors.secondary,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'Mode Offline Lokal',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Text(
                          user?.email ?? '-',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: _StatTile(
                              icon: Icons.workspace_premium_rounded,
                              iconColor: AppColors.streak,
                              bgColor: AppColors.streakLight,
                              label: 'Level',
                              value: '${user?.level ?? 1}',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatTile(
                              icon: Icons.auto_awesome_rounded,
                              iconColor: AppColors.secondary,
                              bgColor: AppColors.secondaryLight,
                              label: 'Total Points',
                              value: '${user?.totalPoints ?? 0} pts',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Toko Mini Fox & Achievement Badges Card
              Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => context.push('/shop'),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.streakLight,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.storefront_rounded,
                            color: AppColors.streak,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Toko Mini Fox & Badges',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontSize: 16),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '$availablePoints pt tersedia • $unlockedBadges/${badges.length} Badges terbuka',
                                style: Theme.of(context).textTheme.bodySmall,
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
              const SizedBox(height: 16),
              // Pengingat & Notifikasi Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.notifications_none_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Pengingat & Notifikasi',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontSize: 16.5),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pengingat Harian Mini Fox',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Text(
                                      'Check-in jam ',
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: reminderState.isBusy
                                          ? null
                                          : () => _pickDailyReminderTime(
                                                reminderState,
                                              ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.streakLight,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: AppColors.streak
                                                .withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Text(
                                          reminderState.formattedTime,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: AppColors.textPrimary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: reminderState.dailyReminderEnabled,
                            activeThumbColor: Colors.white,
                            activeTrackColor: AppColors.secondary,
                            onChanged: reminderState.isBusy
                                ? null
                                : (val) =>
                                    reminderNotifier.toggleDailyReminder(val),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pengingat Deadline Task',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Ingatkan 30 menit sebelum deadline task',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: reminderState.todoDeadlineReminderEnabled,
                            activeThumbColor: Colors.white,
                            activeTrackColor: AppColors.secondary,
                            onChanged: reminderState.isBusy
                                ? null
                                : (val) => reminderNotifier
                                    .toggleTodoDeadlineReminder(val),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed:
                            reminderState.isBusy ? null : _sendTestNotification,
                        icon: const Icon(
                          Icons.notifications_active_outlined,
                          size: 18,
                        ),
                        label: const Text('Tes Notifikasi'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                          backgroundColor: AppColors.primaryLight,
                          side: BorderSide(
                            color: AppColors.primary.withValues(alpha: 0.35),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Keamanan & Backup Data Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.secondaryLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.shield_outlined,
                              color: AppColors.secondary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Keamanan & Backup Data',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontSize: 16.5),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (!authState.isLocalOnly) ...[
                        _SheetActionTile(
                          icon: Icons.lock_reset_rounded,
                          iconColor: AppColors.primary,
                          iconBg: AppColors.primaryLight,
                          title: 'Ganti Password',
                          subtitle:
                              'Perbarui password akun untuk keamanan tambahan',
                          onTap: () async {
                            final changed =
                                await ChangePasswordDialog.show(context);
                            if (changed == true && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Password berhasil diperbarui!'),
                                  backgroundColor: AppColors.secondary,
                                ),
                              );
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                      ],
                      _SheetActionTile(
                        icon: Icons.download_for_offline_outlined,
                        iconColor: AppColors.secondary,
                        iconBg: AppColors.secondaryLight,
                        title: 'Export & Backup Data',
                        subtitle:
                            'Unduh atau salin backup JSON & rekap aktivitas',
                        onTap: () => BackupExportSheet.show(context),
                      ),
                      const SizedBox(height: 10),
                      _SheetActionTile(
                        icon: Icons.menu_book_rounded,
                        iconColor: AppColors.streak,
                        iconBg: AppColors.streakLight,
                        title: 'Panduan & Cara Pakai Foxio',
                        subtitle: 'Tutorial fitur dan cara mengumpulkan poin',
                        onTap: () => FoxTutorialSheet.show(context),
                      ),
                      const SizedBox(height: 10),
                      _SheetActionTile(
                        icon: Icons.dns_outlined,
                        iconColor: AppColors.primaryDark,
                        iconBg: AppColors.primaryLight,
                        title: 'Pengaturan Server API',
                        subtitle: serverConfig.effectiveBaseUrl,
                        onTap: () => ServerUrlDialog.show(context),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              CozyButton(
                label: authState.isLocalOnly
                    ? 'Keluar Mode Offline'
                    : 'Logout',
                backgroundColor: AppColors.error,
                onPressed: () async {
                  if (!authState.isLocalOnly) {
                    await ref.read(authProvider.notifier).logout();
                    return;
                  }
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      title: const Text('Keluar dari Mode Offline?'),
                      content: const Text(
                        'Data offline lokal di perangkat ini akan dibersihkan saat kembali ke layar Login. '
                        'Pastikan kamu sudah membuat Export & Backup Data terlebih dahulu.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Batal'),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.error,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Keluar'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await ref.read(authProvider.notifier).logout();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SheetActionTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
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
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final String label;
  final String value;

  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}
