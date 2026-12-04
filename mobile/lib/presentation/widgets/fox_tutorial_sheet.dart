import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';

class _TutorialStepData {
  final String number;
  final String title;
  final String description;
  final String badge;
  final Color badgeBg;
  final Color badgeFg;
  final IconData icon;

  const _TutorialStepData({
    required this.number,
    required this.title,
    required this.description,
    required this.badge,
    required this.badgeBg,
    required this.badgeFg,
    required this.icon,
  });
}

class FoxTutorialSheet extends StatelessWidget {
  const FoxTutorialSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const FoxTutorialSheet(),
    );
  }

  static const List<_TutorialStepData> _steps = [
    _TutorialStepData(
      number: '1',
      title: 'Kelola Tugas & Sub-tasks',
      description:
          'Ketuk + Task Baru untuk mencatat tugas kuliah atau pribadi, pilih kategori & prioritas, pecah jadi checklist kecil, lalu centang saat selesai.',
      badge: '+10 pts',
      badgeBg: AppColors.primaryLight,
      badgeFg: AppColors.primaryDark,
      icon: Icons.check_circle_outline_rounded,
    ),
    _TutorialStepData(
      number: '2',
      title: 'Bangun Habit & Streak',
      description:
          'Pindah ke tab Habits di Home untuk membuat kebiasaan harian atau mingguan. Check-in setiap hari untuk menjaga api streak menyala!',
      badge: '+15 pts',
      badgeBg: AppColors.secondaryLight,
      badgeFg: AppColors.secondary,
      icon: Icons.local_fire_department_rounded,
    ),
    _TutorialStepData(
      number: '3',
      title: 'Focus Timer (Pomodoro)',
      description:
          'Pilih preset 15/25/45 menit atau ketuk angka timer / tombol Custom untuk mengatur durasi belajar dan istirahat sesuai gayamu.',
      badge: '+15 pts',
      badgeBg: AppColors.streakLight,
      badgeFg: AppColors.streak,
      icon: Icons.timer_rounded,
    ),
    _TutorialStepData(
      number: '4',
      title: 'Toko Aksesoris & Badges',
      description:
          'Tukar poin yang terkumpul untuk membuka Kacamata Belajar, Syal Hangat, Topi Wisuda, atau Headphone Fokus. XP dan Level kamu tetap utuh!',
      badge: 'Poin aman',
      badgeBg: AppColors.streakLight,
      badgeFg: AppColors.textPrimary,
      icon: Icons.storefront_rounded,
    ),
    _TutorialStepData(
      number: '5',
      title: 'Mode Offline & Backup Data',
      description:
          'Semua data otomatis tersimpan di perangkat. Kapan saja, buka tab Profile → Export & Backup Data untuk menyalin atau mengunduh arsip JSON/Teks.',
      badge: 'Privat',
      badgeBg: AppColors.secondaryLight,
      badgeFg: AppColors.secondary,
      icon: Icons.shield_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.sizeOf(context).height * 0.85;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Panduan Cara Pakai Foxio',
                          style: TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Tips cepat produktif dan kumpulkan poin bareng Mini Fox',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _steps.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final step = _steps[index];
                    return Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.borderSubtle),
                            ),
                            child: Center(
                              child: Icon(
                                step.icon,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${step.number}. ${step.title}',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: step.badgeBg,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        step.badge,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: step.badgeFg,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  step.description,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                    height: 1.38,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
