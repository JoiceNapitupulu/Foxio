import '../../core/constants/app_assets.dart';

/// Definisi aksesoris Mini Fox di Toko Aksesoris.
class FoxAccessory {
  final String id;
  final String name;
  final String description;
  final int price;
  final String assetPath;
  final String category;

  const FoxAccessory({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.assetPath,
    required this.category,
  });
}

/// Katalog lengkap aksesoris 3D Mini Fox yang dirender dari Blender.
class FoxShopCatalog {
  FoxShopCatalog._();

  static const List<FoxAccessory> items = [
    FoxAccessory(
      id: 'glasses',
      name: 'Kacamata Belajar',
      description: 'Bingkai klasik cozy untuk sesi baca dan riset panjang.',
      price: 50,
      assetPath: AppAssets.foxAccGlasses,
      category: 'Mata',
    ),
    FoxAccessory(
      id: 'scarf',
      name: 'Syal Hangat',
      description: 'Rajutan sage & krem biar Mini Fox tetap hangat saat belajar.',
      price: 80,
      assetPath: AppAssets.foxAccScarf,
      category: 'Leher',
    ),
    FoxAccessory(
      id: 'gradcap',
      name: 'Topi Wisuda',
      description: 'Toga wisuda dengan rumbai emas untuk pejuang skripsi.',
      price: 120,
      assetPath: AppAssets.foxAccGradCap,
      category: 'Kepala',
    ),
    FoxAccessory(
      id: 'headphones',
      name: 'Headphone Fokus',
      description: 'Headphone studio coral-krem untuk teman mode Pomodoro.',
      price: 150,
      assetPath: AppAssets.foxAccHeadphones,
      category: 'Audio',
    ),
  ];

  static FoxAccessory? findById(String? id) {
    if (id == null) return null;
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }
}

/// Model achievement badge beserta progres saat ini.
class AchievementBadge {
  final String id;
  final String title;
  final String description;
  final String requirementLabel;
  final int current;
  final int target;
  final String iconName;

  const AchievementBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.requirementLabel,
    required this.current,
    required this.target,
    required this.iconName,
  });

  bool get isUnlocked => current >= target;

  double get progress =>
      target <= 0 ? 1.0 : (current / target).clamp(0.0, 1.0);
}
