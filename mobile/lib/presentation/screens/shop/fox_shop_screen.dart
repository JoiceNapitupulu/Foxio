import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/shop_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/shop_provider.dart';

class FoxShopScreen extends ConsumerStatefulWidget {
  const FoxShopScreen({super.key});

  @override
  ConsumerState<FoxShopScreen> createState() => _FoxShopScreenState();
}

class _FoxShopScreenState extends ConsumerState<FoxShopScreen> {
  int _selectedTab = 0; // 0 = Toko Aksesoris, 1 = Achievement Badges

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final shopState = ref.watch(shopProvider);
    final badges = ref.watch(achievementsProvider);

    final totalEarnedPoints = user?.totalPoints ?? 0;
    final availablePoints = shopState.availablePoints(totalEarnedPoints);
    final equipped = shopState.equippedAccessory;
    final previewAsset = equipped?.assetPath ?? AppAssets.foxIdle;
    final unlockedBadgeCount = badges.where((b) => b.isUnlocked).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Mini Fox & Badges'),
        centerTitle: true,
        backgroundColor: AppColors.background,
        elevation: 0,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.streakLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.streak.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.stars_rounded,
                  size: 16,
                  color: AppColors.streak,
                ),
                const SizedBox(width: 4),
                Text(
                  '$availablePoints pt',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPreviewHeroCard(
              previewAsset: previewAsset,
              equipped: equipped,
              availablePoints: availablePoints,
              totalEarnedPoints: totalEarnedPoints,
              unlockedAccessoriesCount: shopState.unlockedIds.length,
              unlockedBadgeCount: unlockedBadgeCount,
              totalBadgeCount: badges.length,
            ),
            const SizedBox(height: 16),
            _buildTabSwitcher(),
            const SizedBox(height: 16),
            if (_selectedTab == 0)
              _buildShopGrid(
                shopState: shopState,
                availablePoints: availablePoints,
              )
            else
              _buildBadgesList(badges),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewHeroCard({
    required String previewAsset,
    required FoxAccessory? equipped,
    required int availablePoints,
    required int totalEarnedPoints,
    required int unlockedAccessoriesCount,
    required int unlockedBadgeCount,
    required int totalBadgeCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 104,
            height: 104,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Image.asset(
              previewAsset,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  equipped != null
                      ? 'Sedang Memakai: ${equipped.name}'
                      : 'Mini Fox Polos',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Poin Tersedia: $availablePoints pt (Total XP: $totalEarnedPoints)',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _MiniMetricPill(
                      icon: Icons.checkroom_rounded,
                      label:
                          '$unlockedAccessoriesCount/${FoxShopCatalog.items.length} Koleksi',
                      bgColor: AppColors.secondaryLight,
                      fgColor: AppColors.secondary,
                    ),
                    _MiniMetricPill(
                      icon: Icons.military_tech_rounded,
                      label: '$unlockedBadgeCount/$totalBadgeCount Badge',
                      bgColor: AppColors.streakLight,
                      fgColor: AppColors.streak,
                    ),
                  ],
                ),
                if (equipped != null) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => ref.read(shopProvider.notifier).unequipAll(),
                    child: const Text(
                      'Lepas aksesoris',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'Toko Aksesoris',
              icon: Icons.storefront_rounded,
              selected: _selectedTab == 0,
              onTap: () => setState(() => _selectedTab = 0),
            ),
          ),
          Expanded(
            child: _SegmentButton(
              label: 'Achievement Badges',
              icon: Icons.emoji_events_rounded,
              selected: _selectedTab == 1,
              onTap: () => setState(() => _selectedTab = 1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShopGrid({
    required ShopState shopState,
    required int availablePoints,
  }) {
    const items = FoxShopCatalog.items;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 256,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        final isUnlocked = shopState.isUnlocked(item.id);
        final isEquipped = shopState.isEquipped(item.id);
        final canAfford = availablePoints >= item.price;

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isEquipped
                  ? AppColors.primary
                  : AppColors.borderSubtle,
              width: isEquipped ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.category,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  if (isEquipped)
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: AppColors.primary,
                    )
                  else if (isUnlocked)
                    const Icon(
                      Icons.lock_open_rounded,
                      size: 16,
                      color: AppColors.secondary,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Image.asset(
                    item.assetPath,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 36,
                child: ElevatedButton(
                  onPressed: () => _handleItemTap(
                    item: item,
                    isUnlocked: isUnlocked,
                    availablePoints: availablePoints,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isEquipped
                        ? AppColors.secondary
                        : (isUnlocked || canAfford)
                        ? AppColors.primary
                        : AppColors.surfaceVariant,
                    foregroundColor: (isUnlocked || canAfford || isEquipped)
                        ? Colors.white
                        : AppColors.textMuted,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    isEquipped
                        ? 'Dipakai'
                        : isUnlocked
                        ? 'Pakai'
                        : canAfford
                        ? 'Buka · ${item.price} pt'
                        : '${item.price} pt',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleItemTap({
    required FoxAccessory item,
    required bool isUnlocked,
    required int availablePoints,
  }) async {
    if (isUnlocked) {
      await ref.read(shopProvider.notifier).toggleEquip(item.id);
      return;
    }

    if (availablePoints < item.price) {
      if (!mounted) return;
      final needed = item.price - availablePoints;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Poin kurang $needed pt lagi. Selesaikan tugas, habit, atau Focus Timer ya!',
          ),
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Buka ${item.name}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 96,
                height: 96,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Image.asset(item.assetPath, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Harga: ${item.price} poin\n'
              'Sisa poin setelah beli: ${availablePoints - item.price} pt\n'
              '(XP dan Level kamu tetap aman.)',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Beli & Pakai'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final ok = await ref.read(shopProvider.notifier).buyAccessory(item);
      if (ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${item.name} terbuka dan langsung dipakai Mini Fox!'),
          ),
        );
      }
    }
  }

  Widget _buildBadgesList(List<AchievementBadge> badges) {
    return Column(
      children: badges.map((badge) {
        final unlocked = badge.isUnlocked;
        final clampedCurrent = badge.current > badge.target
            ? badge.target
            : badge.current;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: unlocked
                  ? AppColors.streak.withValues(alpha: 0.6)
                  : AppColors.borderSubtle,
              width: unlocked ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: unlocked
                      ? AppColors.streakLight
                      : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _badgeIcon(badge.iconName),
                  size: 24,
                  color: unlocked ? AppColors.streak : AppColors.textMuted,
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
                            badge.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: unlocked
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: unlocked
                                ? AppColors.secondaryLight
                                : AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            unlocked ? 'Terbuka' : '$clampedCurrent/${badge.target}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: unlocked
                                  ? AppColors.secondary
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      badge.description,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: badge.progress,
                        minHeight: 6,
                        backgroundColor: AppColors.surfaceVariant,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          unlocked ? AppColors.secondary : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  IconData _badgeIcon(String name) {
    switch (name) {
      case 'check':
        return Icons.check_circle_rounded;
      case 'task_alt':
        return Icons.task_alt_rounded;
      case 'flame':
        return Icons.local_fire_department_rounded;
      case 'trophy':
        return Icons.emoji_events_rounded;
      case 'timer':
        return Icons.timer_rounded;
      case 'star':
        return Icons.auto_awesome_rounded;
      case 'shopping_bag':
        return Icons.shopping_bag_rounded;
      default:
        return Icons.military_tech_rounded;
    }
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniMetricPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bgColor;
  final Color fgColor;

  const _MiniMetricPill({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fgColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}
