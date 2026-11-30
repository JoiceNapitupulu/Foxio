import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import '../providers/server_config_provider.dart';

class ServerUrlDialog extends ConsumerStatefulWidget {
  const ServerUrlDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const ServerUrlDialog(),
    );
  }

  @override
  ConsumerState<ServerUrlDialog> createState() => _ServerUrlDialogState();
}

class _ServerUrlDialogState extends ConsumerState<ServerUrlDialog> {
  late final TextEditingController _urlController;
  String? _errorText;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final customUrl = ref.read(serverConfigProvider).customBaseUrl ?? '';
    _urlController = TextEditingController(text: customUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final raw = _urlController.text;
    final check = ServerUrlHelper.validateAndNormalize(raw);
    if (check.error != null) {
      setState(() => _errorText = check.error);
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final error = await ref.read(serverConfigProvider.notifier).setServerUrl(raw);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _isSaving = false;
        _errorText = error;
      });
      return;
    }

    Navigator.of(context).pop();
    final msg = check.isInsecureNonLocal
        ? 'URL server disimpan. Disarankan memakai HTTPS di jaringan publik.'
        : 'URL server berhasil diperbarui!';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: check.isInsecureNonLocal
            ? AppColors.streak
            : AppColors.secondary,
      ),
    );
  }

  Future<void> _resetDefault() async {
    setState(() => _isSaving = true);
    await ref.read(serverConfigProvider.notifier).resetToDefault();
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('URL server dikembalikan ke pengaturan default.'),
        backgroundColor: AppColors.secondary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final serverConfig = ref.watch(serverConfigProvider);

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
              Icons.dns_outlined,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Pengaturan Server API',
              style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'URL aktif: ${serverConfig.effectiveBaseUrl}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            if (_errorText != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _errorText!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.error,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _urlController,
              enabled: !_isSaving,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'URL Server Self-Hosted',
                hintText: 'https://foxio.domainmu.com/api',
                prefixIcon: Icon(Icons.link_rounded, size: 20),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: const Text(
                'Tips keamanan: gunakan HTTPS jika terhubung lewat Wi-Fi publik/internet. '
                'Biarkan kosong untuk kembali ke localhost default.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : _resetDefault,
          child: const Text('Reset Default'),
        ),
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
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
