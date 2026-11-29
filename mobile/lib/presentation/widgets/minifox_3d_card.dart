import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../providers/todo_provider.dart';

class MiniFox3dCard extends StatefulWidget {
  final bool? initial3dEnabled;
  final MascotMood mood;
  final String? rewardBannerText;
  final int completedCount;
  final int totalCount;
  final String? equippedAccessoryAsset;
  final String? equippedAccessoryName;
  final VoidCallback? onOpenShop;

  const MiniFox3dCard({
    super.key,
    this.initial3dEnabled,
    this.mood = MascotMood.idle,
    this.rewardBannerText,
    this.completedCount = 0,
    this.totalCount = 0,
    this.equippedAccessoryAsset,
    this.equippedAccessoryName,
    this.onOpenShop,
  });

  @override
  State<MiniFox3dCard> createState() => _MiniFox3dCardState();
}

class _MiniFox3dCardState extends State<MiniFox3dCard>
    with TickerProviderStateMixin {
  late bool _is3dEnabled;
  late final AnimationController _breathController;
  late final Animation<double> _breathOffset;
  late final AnimationController _squishController;
  late final Animation<double> _squishScale;

  bool get _supports3dPlatform =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    _is3dEnabled = widget.initial3dEnabled ??
        (widget.equippedAccessoryAsset == null && _supports3dPlatform);

    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _breathOffset = Tween<double>(begin: -4.0, end: 4.0).animate(
      CurvedAnimation(parent: _breathController, curve: Curves.easeInOut),
    );

    _squishController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );

    _squishScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.91)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.91, end: 1.05)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.05, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
    ]).animate(_squishController);
  }

  @override
  void didUpdateWidget(covariant MiniFox3dCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood == MascotMood.idle && widget.mood != MascotMood.idle) {
      _squishController.forward(from: 0.0);
    }
    if (widget.equippedAccessoryAsset != oldWidget.equippedAccessoryAsset &&
        widget.equippedAccessoryAsset != null) {
      _is3dEnabled = false;
    }
  }

  @override
  void dispose() {
    _breathController.dispose();
    _squishController.dispose();
    super.dispose();
  }

  void _triggerTapSquish() {
    _squishController.forward(from: 0.0);
  }

  Widget _buildAnimated2dFox(String assetPath, Key key) {
    return GestureDetector(
      key: key,
      onTap: _triggerTapSquish,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _breathController,
          _squishController,
        ]),
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, _breathOffset.value),
            child: Transform.scale(
              scale: _squishScale.value,
              child: child,
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Image.asset(
            assetPath,
            fit: BoxFit.contain,
            cacheWidth: 512,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isCelebrating = widget.mood == MascotMood.excited ||
        widget.mood == MascotMood.levelUp;
    final bool isLevelUp = widget.mood == MascotMood.levelUp;
    final bool isSleepy = widget.mood == MascotMood.sleepy;
    final double progress = widget.totalCount == 0
        ? 0.0
        : (widget.completedCount / widget.totalCount).clamp(0.0, 1.0);
    final int percent = (progress * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        child: Column(
          children: [
            // Top Pills Row: Hint Badge & 3D/2D Toggle
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isCelebrating
                            ? Icons.auto_awesome_rounded
                            : (isSleepy
                                ? Icons.bedtime_rounded
                                : (_is3dEnabled
                                    ? Icons.threesixty_rounded
                                    : Icons.touch_app_rounded)),
                        size: 14,
                        color: isCelebrating
                            ? AppColors.primaryDark
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isCelebrating
                            ? (isLevelUp ? 'Level Up!' : 'Hebat!')
                            : (isSleepy
                                ? 'Ayo Bangkit!'
                                : (_is3dEnabled
                                    ? '360° • Putar Mini Fox'
                                    : 'Tap Mini Fox')),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isCelebrating
                                  ? AppColors.primaryDark
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 11.5,
                            ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.onOpenShop != null) ...[
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: widget.onOpenShop,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: widget.equippedAccessoryAsset != null
                                ? AppColors.streakLight
                                : AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: widget.equippedAccessoryAsset != null
                                  ? AppColors.streak.withValues(alpha: 0.45)
                                  : AppColors.border,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.storefront_rounded,
                                size: 13,
                                color: widget.equippedAccessoryAsset != null
                                    ? AppColors.streak
                                    : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Toko',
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
                      ),
                      const SizedBox(width: 6),
                    ],
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        setState(() => _is3dEnabled = !_is3dEnabled);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _is3dEnabled
                              ? AppColors.primaryLight
                              : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _is3dEnabled
                                ? AppColors.primary.withValues(alpha: 0.35)
                                : AppColors.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _is3dEnabled
                                  ? Icons.view_in_ar_rounded
                                  : Icons.eco_rounded,
                              size: 13,
                              color: _is3dEnabled
                                  ? AppColors.primaryDark
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _is3dEnabled ? '3D' : '2D',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: _is3dEnabled
                                        ? AppColors.primaryDark
                                        : AppColors.textSecondary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11.5,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Interactive 3D / Celebratory Mascot Stage
            SizedBox(
              height: 210,
              width: double.infinity,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Soft Radial Glow (Warm Honey for Level Up, Blush Peach otherwise)
                  Container(
                    width: 178,
                    height: 178,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          isLevelUp
                              ? AppColors.streakLight
                              : AppColors.primaryLight,
                          (isLevelUp
                                  ? AppColors.streakLight
                                  : AppColors.primaryLight)
                              .withValues(alpha: 0.35),
                          AppColors.surface.withValues(alpha: 0.0),
                        ],
                        stops: const [0.45, 0.78, 1.0],
                      ),
                    ),
                  ),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeIn,
                    child: isCelebrating
                        ? TweenAnimationBuilder<double>(
                            key: ValueKey<MascotMood>(widget.mood),
                            tween: Tween<double>(begin: 0.85, end: 1.0),
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.elasticOut,
                            builder: (context, scale, child) {
                              return Transform.scale(
                                scale: scale,
                                child: child,
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Image.asset(
                                isLevelUp
                                    ? AppAssets.foxLevelUp
                                    : AppAssets.foxExcited,
                                fit: BoxFit.contain,
                                cacheWidth: 512,
                              ),
                            ),
                          )
                        : (isSleepy
                            ? _buildAnimated2dFox(
                                AppAssets.foxSleepy,
                                const ValueKey<String>('2d_sleepy'),
                              )
                            : (_is3dEnabled
                                ? SizedBox.expand(
                                    key: const ValueKey<String>('3d_idle'),
                                    child: ModelViewer(
                                      src: kIsWeb
                                          ? 'assets/${AppAssets.fox3dIdle}'
                                          : AppAssets.fox3dIdle,
                                      poster: kIsWeb
                                          ? 'assets/${AppAssets.foxIdle}'
                                          : null,
                                      alt: 'Mini Fox 3D Companion',
                                      autoPlay: true,
                                      cameraControls: true,
                                      disableZoom: true,
                                      disablePan: true,
                                      touchAction: TouchAction.panY,
                                      interactionPrompt: InteractionPrompt.none,
                                      minCameraOrbit: 'auto 60deg auto',
                                      maxCameraOrbit: 'auto 95deg auto',
                                      backgroundColor: Colors.transparent,
                                      shadowIntensity: 0.25,
                                      exposure: 1.05,
                                      debugLogging: false,
                                    ),
                                  )
                                : _buildAnimated2dFox(
                                    widget.equippedAccessoryAsset ??
                                        AppAssets.foxIdle,
                                    ValueKey<String>(
                                      '2d_idle_${widget.equippedAccessoryAsset ?? 'plain'}',
                                    ),
                                  ))),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Reward Pill Banner OR Default Cozy Caption
            if (widget.rewardBannerText != null)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isLevelUp
                      ? AppColors.streakLight
                      : AppColors.secondaryLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: (isLevelUp ? AppColors.streak : AppColors.secondary)
                        .withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isLevelUp
                          ? Icons.workspace_premium_rounded
                          : Icons.celebration_rounded,
                      size: 16,
                      color: isLevelUp
                          ? AppColors.streak
                          : AppColors.secondary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        widget.rewardBannerText!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              Text(
                isSleepy
                    ? 'Mini Fox mulai mengantuk...'
                    : 'Mini Fox is cheering for you!',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      color: AppColors.textPrimary,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                isSleepy
                    ? 'Streak sempat terhenti atau hari sudah larut? Centang 1 task atau habit untuk menyemangati Mini Fox lagi!'
                    : 'Complete a task (+10 pts) or habit (+15 pts) to help your sprout grow.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 13,
                      height: 1.4,
                    ),
              ),
            ],

            const SizedBox(height: 14),

            // Today's Progress Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Progress Hari Ini',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                      ),
                      Text(
                        '${widget.completedCount} / ${widget.totalCount} selesai ($percent%)',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: AppColors.secondaryLight,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
