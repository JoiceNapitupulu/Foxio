import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';

class PointsGuideBadge extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onOpenTutorial;

  const PointsGuideBadge({
    super.key,
    required this.label,
    this.icon = Icons.star_rounded,
    this.onOpenTutorial,
  });

  @override
  State<PointsGuideBadge> createState() => _PointsGuideBadgeState();
}

class _PointsGuideBadgeState extends State<PointsGuideBadge> {
  final OverlayPortalController _overlayController = OverlayPortalController();
  final LayerLink _layerLink = LayerLink();

  bool _isHoveringTrigger = false;
  bool _isHoveringCard = false;
  Timer? _hideTimer;

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  void _showPopover() {
    _hideTimer?.cancel();
    if (!_overlayController.isShowing) {
      _overlayController.show();
    }
  }

  void _hidePopover() {
    _hideTimer?.cancel();
    if (_overlayController.isShowing) {
      _overlayController.hide();
    }
  }

  void _scheduleHideIfNotHovered() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 180), () {
      if (!mounted) return;
      if (!_isHoveringTrigger && !_isHoveringCard) {
        _hidePopover();
      }
    });
  }

  void _toggleByTap() {
    if (_overlayController.isShowing) {
      _hidePopover();
    } else {
      _showPopover();
    }
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      controller: _overlayController,
      overlayChildBuilder: (overlayContext) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _hidePopover,
                child: const SizedBox.expand(),
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              targetAnchor: Alignment.bottomRight,
              followerAnchor: Alignment.topRight,
              offset: const Offset(0, 8),
              child: MouseRegion(
                onEnter: (_) {
                  _isHoveringCard = true;
                  _hideTimer?.cancel();
                },
                onExit: (_) {
                  _isHoveringCard = false;
                  _scheduleHideIfNotHovered();
                },
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: 264,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.streak.withValues(alpha: 0.55),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: AppColors.streakLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                size: 16,
                                color: AppColors.streak,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Cara Tambah Poin & XP',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const _RewardRow(
                          title: 'Selesaikan Tugas (To-Do)',
                          reward: '+10 pts',
                        ),
                        const SizedBox(height: 6),
                        const _RewardRow(
                          title: 'Check-in Habit',
                          reward: '+15 pts',
                        ),
                        const SizedBox(height: 6),
                        const _RewardRow(
                          title: 'Selesaikan Focus Timer',
                          reward: '+15 pts',
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Menukar poin di Toko Aksesoris tidak menurunkan XP & Level.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              height: 1.3,
                            ),
                          ),
                        ),
                        if (widget.onOpenTutorial != null) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                _hidePopover();
                                widget.onOpenTutorial?.call();
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text(
                                'Lihat Panduan Lengkap →',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      child: CompositedTransformTarget(
        link: _layerLink,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) {
            _isHoveringTrigger = true;
            _showPopover();
          },
          onExit: (_) {
            _isHoveringTrigger = false;
            _scheduleHideIfNotHovered();
          },
          child: Tooltip(
            message: 'Ketuk atau arahkan kursor untuk cara tambah poin',
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: _toggleByTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.streakLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.streak.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.icon,
                      color: AppColors.streak,
                      size: 16,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      widget.label,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.info_outline_rounded,
                      size: 13,
                      color: AppColors.textSecondary.withValues(alpha: 0.75),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RewardRow extends StatelessWidget {
  final String title;
  final String reward;

  const _RewardRow({
    required this.title,
    required this.reward,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            reward,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDark,
            ),
          ),
        ),
      ],
    );
  }
}
