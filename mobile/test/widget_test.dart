import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foxio_mobile/core/utils/backup_export_builder.dart';
import 'package:foxio_mobile/data/local/local_storage_service.dart';
import 'package:foxio_mobile/data/local/todo_local_datasource.dart';
import 'package:foxio_mobile/data/models/stats_models.dart';
import 'package:foxio_mobile/data/models/todo_model.dart';
import 'package:foxio_mobile/domain/entities/habit_entity.dart';
import 'package:foxio_mobile/domain/entities/shop_models.dart';
import 'package:foxio_mobile/domain/entities/todo_entity.dart';
import 'package:foxio_mobile/domain/entities/user_entity.dart';
import 'package:foxio_mobile/main.dart';
import 'package:foxio_mobile/presentation/providers/focus_provider.dart';
import 'package:foxio_mobile/presentation/providers/server_config_provider.dart';
import 'package:foxio_mobile/presentation/providers/shop_provider.dart';
import 'package:foxio_mobile/presentation/providers/todo_provider.dart';
import 'package:foxio_mobile/presentation/screens/auth/login_screen.dart';
import 'package:foxio_mobile/presentation/screens/auth/register_screen.dart';
import 'package:foxio_mobile/presentation/screens/calendar/calendar_screen.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:foxio_mobile/presentation/screens/focus/focus_screen.dart';
import 'package:foxio_mobile/presentation/screens/onboarding/onboarding_screen.dart';
import 'package:foxio_mobile/presentation/screens/profile/profile_screen.dart';
import 'package:foxio_mobile/presentation/screens/shop/fox_shop_screen.dart';
import 'package:foxio_mobile/presentation/widgets/backup_export_sheet.dart';
import 'package:foxio_mobile/presentation/widgets/change_password_dialog.dart';
import 'package:foxio_mobile/presentation/widgets/fox_tutorial_sheet.dart';
import 'package:foxio_mobile/presentation/widgets/habit_item_card.dart';
import 'package:foxio_mobile/presentation/widgets/minifox_3d_card.dart';
import 'package:foxio_mobile/presentation/widgets/points_guide_badge.dart';
import 'package:foxio_mobile/presentation/widgets/server_url_dialog.dart';
import 'package:foxio_mobile/presentation/widgets/todo_item_card.dart';
import 'package:foxio_mobile/presentation/widgets/user_avatar.dart';
import 'package:foxio_mobile/presentation/widgets/weekly_activity_chart.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Foxio app boots to SplashScreen', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: FoxioApp(),
      ),
    );

    expect(find.text('Foxio'), findsOneWidget);
    expect(find.text('Grow your day, one task at a time'), findsOneWidget);
  });

  testWidgets('MiniFox3dCard renders cozy 2D fallback and caption',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MiniFox3dCard(initial3dEnabled: false),
        ),
      ),
    );

    expect(find.text('Mini Fox is cheering for you!'), findsOneWidget);
    expect(find.text('2D'), findsOneWidget);
  });

  testWidgets('MiniFox3dCard displays excited reward banner and progress',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MiniFox3dCard(
              initial3dEnabled: false,
              mood: MascotMood.excited,
              rewardBannerText: 'Yay! Task selesai (+10 pts)',
              completedCount: 2,
              totalCount: 4,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Yay! Task selesai (+10 pts)'), findsOneWidget);
    expect(find.text('2 / 4 selesai (50%)'), findsOneWidget);
    expect(find.text('Hebat!'), findsOneWidget);
  });

  testWidgets('UserAvatar renders default preset and custom base64 photo',
      (WidgetTester tester) async {
    const sampleBase64Png =
        'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              UserAvatar(
                avatarData: null,
                onTap: () {},
              ),
              const UserAvatar(
                avatarData: sampleBase64Png,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is MemoryImage,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate((widget) {
        if (widget is! Image) return false;
        final provider = widget.image;
        return provider is AssetImage ||
            (provider is ResizeImage && provider.imageProvider is AssetImage);
      }),
      findsOneWidget,
    );
  });

  testWidgets('HabitItemCard displays streak badge and toggles completion',
      (WidgetTester tester) async {
    bool toggled = false;
    final now = DateTime(2026, 11, 29);
    final habit = HabitEntity(
      id: 'habit-1',
      title: 'Baca buku 15 menit',
      frequency: HabitFrequency.daily,
      currentStreak: 4,
      longestStreak: 7,
      isCompletedToday: false,
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HabitItemCard(
            habit: habit,
            onToggleToday: () => toggled = true,
            onTap: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('Baca buku 15 menit'), findsOneWidget);
    expect(find.text('Harian'), findsOneWidget);
    expect(find.text('4 hari streak'), findsOneWidget);
    expect(find.text('Rekor 7'), findsOneWidget);
    expect(find.text('+15 pts'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Tandai habit Baca buku 15 menit'));
    expect(toggled, isTrue);
  });

  testWidgets('WeeklyActivityChart renders 7 days and legend cleanly',
      (WidgetTester tester) async {
    final days = [
      const DailyStatModel(
          date: '2026-11-23', todosCompleted: 2, habitsCompleted: 1),
      const DailyStatModel(
          date: '2026-11-24', todosCompleted: 1, habitsCompleted: 2),
      const DailyStatModel(
          date: '2026-11-25', todosCompleted: 0, habitsCompleted: 1),
      const DailyStatModel(
          date: '2026-11-26', todosCompleted: 3, habitsCompleted: 2),
      const DailyStatModel(
          date: '2026-11-27', todosCompleted: 0, habitsCompleted: 0),
      const DailyStatModel(
          date: '2026-11-28', todosCompleted: 1, habitsCompleted: 1),
      const DailyStatModel(
          date: '2026-11-29', todosCompleted: 2, habitsCompleted: 2),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: WeeklyActivityChart(days: days),
          ),
        ),
      ),
    );

    for (final label in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('Habits'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('CalendarScreen renders weekday headers and Hari Ini navigation',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: CalendarScreen(),
        ),
      ),
    );

    expect(find.text('Calendar'), findsOneWidget);
    for (final day in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']) {
      expect(find.text(day), findsOneWidget);
    }

    await tester.tap(find.byTooltip('Bulan berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Hari Ini'), findsOneWidget);
  });

  testWidgets('ProfileScreen renders Pengingat & Notifikasi controls cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: ProfileScreen(),
        ),
      ),
    );

    expect(find.text('Pengingat & Notifikasi'), findsOneWidget);
    expect(find.text('Pengingat Harian Mini Fox'), findsOneWidget);
    expect(find.text('Pengingat Deadline Task'), findsOneWidget);
    expect(find.text('Tes Notifikasi'), findsOneWidget);
    expect(find.text('Keamanan & Backup Data'), findsOneWidget);
    expect(find.text('Ganti Password'), findsOneWidget);
    expect(find.text('Export & Backup Data'), findsOneWidget);
    expect(find.text('Pengaturan Server API'), findsOneWidget);
  });

  testWidgets('MiniFox3dCard displays sleepy state on streak break',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MiniFox3dCard(
              initial3dEnabled: false,
              mood: MascotMood.sleepy,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Ayo Bangkit!'), findsOneWidget);
    expect(find.text('Mini Fox mulai mengantuk...'), findsOneWidget);
  });

  testWidgets('TodoItemCard displays category and priority chips cleanly',
      (WidgetTester tester) async {
    final now = DateTime(2026, 11, 29);
    final todo = TodoEntity(
      id: 'todo-1',
      title: 'Kumpulkan Laporan Basis Data',
      category: 'Kuliah',
      priority: TodoPriority.high,
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TodoItemCard(
            todo: todo,
            onToggleComplete: () {},
            onTap: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('Kumpulkan Laporan Basis Data'), findsOneWidget);
    expect(find.text('Kuliah'), findsOneWidget);
    expect(find.text('Tinggi'), findsOneWidget);
    expect(find.text('+10 pts'), findsOneWidget);
  });

  testWidgets('FocusScreen renders Pomodoro timer and switches presets',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: FocusScreen(),
        ),
      ),
    );

    expect(find.text('Focus Timer'), findsOneWidget);
    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('Fokus'), findsWidgets);
    expect(find.text('Istirahat'), findsOneWidget);
    expect(find.text('Mulai Fokus'), findsOneWidget);

    await tester.tap(find.text('15 mnt'));
    await tester.pump();
    expect(find.text('15:00'), findsOneWidget);
  });

  testWidgets('TodoItemCard renders sub-task progress and toggles inline',
      (WidgetTester tester) async {
    String? toggledSubId;
    final now = DateTime(2026, 11, 29);
    final todo = TodoEntity(
      id: 'todo-sub',
      title: 'Selesaikan Skripsi Bab 1',
      category: 'Kuliah',
      priority: TodoPriority.high,
      subTasks: const [
        SubTaskEntity(id: 'sub-1', title: 'Cari 5 jurnal', isCompleted: true),
        SubTaskEntity(id: 'sub-2', title: 'Tulis rumusan', isCompleted: false),
      ],
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TodoItemCard(
            todo: todo,
            onToggleComplete: () {},
            onToggleSubTask: (id) => toggledSubId = id,
            onTap: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('1/2 langkah'), findsOneWidget);
    expect(find.text('Cari 5 jurnal'), findsOneWidget);
    expect(find.text('Tulis rumusan'), findsOneWidget);

    await tester.tap(find.text('Tulis rumusan'));
    expect(toggledSubId, equals('sub-2'));
  });

  testWidgets('OnboardingScreen navigates through 3 slides cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: OnboardingScreen(),
        ),
      ),
    );

    expect(find.text('Atur Hari Kuliah Tanpa Stres'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Bangun Streak & Fokus Bareng Mini Fox'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Kumpulkan Poin & Naik Level'), findsOneWidget);
    expect(find.text('Mulai Sekarang'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
  });

  testWidgets('FoxShopScreen renders accessories and achievement badges tabs',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: FoxShopScreen(),
        ),
      ),
    );

    expect(find.text('Mini Fox & Badges'), findsOneWidget);
    expect(find.text('Kacamata Belajar'), findsOneWidget);
    expect(find.text('Syal Hangat'), findsOneWidget);
    expect(find.text('Topi Wisuda'), findsOneWidget);
    expect(find.text('Headphone Fokus'), findsOneWidget);

    await tester.tap(find.text('Achievement Badges'));
    await tester.pumpAndSettle();

    expect(find.text('Langkah Pertama'), findsOneWidget);
    expect(find.text('Kolektor Mini Fox'), findsOneWidget);
  });

  test('BackupExportBuilder builds valid JSON and Indonesian text summary', () {
    final now = DateTime(2026, 11, 30, 9, 30);
    const user = UserEntity(
      id: 'user-1',
      email: 'fox@foxio.app',
      displayName: 'Budi',
      level: 3,
      totalPoints: 240,
    );
    final todos = [
      TodoEntity(
        id: 'todo-1',
        title: 'Skripsi Bab 2',
        category: 'Kuliah',
        priority: TodoPriority.high,
        subTasks: const [
          SubTaskEntity(id: 'sub-1', title: 'Cari jurnal', isCompleted: true),
        ],
        isCompleted: false,
        createdAt: now,
        updatedAt: now,
      ),
    ];
    final habits = [
      HabitEntity(
        id: 'habit-1',
        title: 'Baca 20 menit',
        frequency: HabitFrequency.daily,
        currentStreak: 4,
        longestStreak: 7,
        isCompletedToday: true,
        createdAt: now,
        updatedAt: now,
      ),
    ];
    const focusState = FocusState(
      completedSessionsToday: 2,
      totalFocusMinutesToday: 50,
    );
    const shopState = ShopState(
      spentPoints: 50,
      unlockedIds: {'glasses'},
      equippedId: 'glasses',
    );
    const badges = [
      AchievementBadge(
        id: 'first_task',
        title: 'Langkah Pertama',
        description: 'Desc',
        requirementLabel: '1 tugas selesai',
        current: 1,
        target: 1,
        iconName: 'check',
      ),
    ];

    final jsonStr = BackupExportBuilder.buildJsonBackup(
      user: user,
      todos: todos,
      habits: habits,
      focusState: focusState,
      shopState: shopState,
      badges: badges,
      now: now,
    );
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    expect(decoded['app'], equals('Foxio'));
    expect((decoded['todos'] as List).length, equals(1));
    expect((decoded['habits'] as List).length, equals(1));
    expect((decoded['achievements'] as List).length, equals(1));

    final summary = BackupExportBuilder.buildTextSummary(
      user: user,
      todos: todos,
      habits: habits,
      focusState: focusState,
      shopState: shopState,
      badges: badges,
      now: now,
    );
    expect(summary, contains('FOXIO - REKAP AKTIVITAS & BACKUP DATA'));
    expect(summary, contains('Skripsi Bab 2'));
    expect(summary, contains('Baca 20 menit'));
    expect(summary, contains('Langkah Pertama: TERBUKA'));
  });

  testWidgets('ChangePasswordDialog validates short and mismatched passwords',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: ChangePasswordDialog(),
          ),
        ),
      ),
    );

    expect(find.text('Ganti Password'), findsOneWidget);
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(3));

    await tester.enterText(fields.at(0), 'oldpass');
    await tester.enterText(fields.at(1), '123');
    await tester.enterText(fields.at(2), '123');
    await tester.tap(find.text('Simpan Password'));
    await tester.pump();
    expect(find.text('Password baru minimal 6 karakter.'), findsOneWidget);

    await tester.enterText(fields.at(1), 'newpass123');
    await tester.enterText(fields.at(2), 'different123');
    await tester.tap(find.text('Simpan Password'));
    await tester.pump();
    expect(find.text('Konfirmasi password tidak cocok.'), findsOneWidget);
  });

  testWidgets('BackupExportSheet renders JSON and text formats and switches cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: BackupExportSheet(),
          ),
        ),
      ),
    );

    expect(find.text('Export & Backup Data'), findsOneWidget);
    expect(find.text('Backup JSON'), findsOneWidget);
    expect(find.text('Rekap Aktivitas'), findsOneWidget);
    expect(find.text('Salin Data'), findsOneWidget);
    expect(find.text('Unduh File'), findsOneWidget);

    await tester.tap(find.text('Rekap Aktivitas'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('FOXIO - REKAP AKTIVITAS & BACKUP DATA'),
      findsOneWidget,
    );
  });

  test('ServerUrlHelper validates and normalizes URLs cleanly', () {
    final autoApi = ServerUrlHelper.validateAndNormalize('https://foxio.me/');
    expect(autoApi.error, isNull);
    expect(autoApi.normalized, equals('https://foxio.me/api'));
    expect(autoApi.isInsecureNonLocal, isFalse);

    final insecure = ServerUrlHelper.validateAndNormalize('http://192.168.1.5:5188');
    expect(insecure.error, isNull);
    expect(insecure.normalized, equals('http://192.168.1.5:5188/api'));
    expect(insecure.isInsecureNonLocal, isTrue);

    final invalid = ServerUrlHelper.validateAndNormalize('ftp://example.com');
    expect(invalid.error, isNotNull);

    final reset = ServerUrlHelper.validateAndNormalize('   ');
    expect(reset.error, isNull);
    expect(reset.normalized, isEmpty);
  });

  testWidgets('LoginScreen shows offline mode option and server URL button',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: LoginScreen(),
        ),
      ),
    );

    expect(find.text('Lanjut Tanpa Akun (Mode Offline)'), findsOneWidget);
    expect(find.text('Atur URL Server'), findsOneWidget);
  });

  testWidgets('ServerUrlDialog validates invalid URL and shows controls',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: ServerUrlDialog(),
          ),
        ),
      ),
    );

    expect(find.text('Pengaturan Server API'), findsOneWidget);
    expect(find.text('Reset Default'), findsOneWidget);
    expect(find.text('Simpan'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'not-a-valid-url');
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(
      find.text(
        'URL harus diawali http:// atau https:// dengan alamat host valid.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('RegisterScreen shows offline mode option and server URL button',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: RegisterScreen(),
        ),
      ),
    );

    expect(find.text('Lanjut Tanpa Akun (Mode Offline)'), findsOneWidget);
    expect(find.text('Atur URL Server'), findsOneWidget);
  });

  test('Offline mode user profile and todos persist across Hive close & reopen',
      () async {
    final tempDir = Directory.systemTemp.createTempSync('foxio_hive_test_');
    try {
      Hive.init(tempDir.path);
      await Future.wait([
        Hive.openBox(LocalStorageService.authBoxName),
        Hive.openBox(LocalStorageService.todosBoxName),
        Hive.openBox(LocalStorageService.habitsBoxName),
      ]);

      final storage = LocalStorageService();
      final todoLocal = TodoLocalDataSource(storage);

      await storage.setLocalOnlyMode(true);
      await storage.saveUser({
        'id': 'local-fox-user',
        'email': 'offline@local',
        'displayName': 'Jois',
        'level': 2,
        'totalPoints': 130,
      });

      final now = DateTime(2026, 12, 4, 14, 0);
      await todoLocal.saveTodo(
        TodoModel(
          id: 'todo-offline-1',
          title: 'Belajar offline Foxio',
          createdAt: now,
          updatedAt: now,
          isSynced: false,
        ),
      );

      await Hive.close();

      Hive.init(tempDir.path);
      await Future.wait([
        Hive.openBox(LocalStorageService.authBoxName),
        Hive.openBox(LocalStorageService.todosBoxName),
        Hive.openBox(LocalStorageService.habitsBoxName),
      ]);

      final reopenedStorage = LocalStorageService();
      final reopenedTodos = TodoLocalDataSource(reopenedStorage);

      expect(reopenedStorage.isLocalOnlyMode(), isTrue);
      final savedUser = reopenedStorage.getUser();
      expect(savedUser, isNotNull);
      expect(savedUser!['displayName'], equals('Jois'));
      expect(savedUser['totalPoints'], equals(130));
      expect(savedUser['level'], equals(2));

      final todos = reopenedTodos.getActiveTodos();
      expect(todos.length, equals(1));
      expect(todos.first.title, equals('Belajar offline Foxio'));
    } finally {
      await Hive.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    }
  });

  testWidgets('PointsGuideBadge opens floating reward guide on tap',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: EdgeInsets.all(20),
              child: PointsGuideBadge(label: 'Lv.2 · 120 pts'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Lv.2 · 120 pts'), findsOneWidget);
    expect(find.text('Cara Tambah Poin & XP'), findsNothing);

    await tester.tap(find.text('Lv.2 · 120 pts'));
    await tester.pumpAndSettle();

    expect(find.text('Cara Tambah Poin & XP'), findsOneWidget);
    expect(find.text('+10 pts'), findsOneWidget);
    expect(find.text('+15 pts'), findsNWidgets(2));
  });

  testWidgets('FoxTutorialSheet renders 5 tutorial steps clearly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FoxTutorialSheet(),
        ),
      ),
    );

    expect(find.text('Panduan Cara Pakai Foxio'), findsOneWidget);
    expect(find.text('1. Kelola Tugas & Sub-tasks'), findsOneWidget);
    expect(find.text('3. Focus Timer (Pomodoro)'), findsOneWidget);
  });

  testWidgets('FocusScreen allows editing custom timer duration',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: FocusScreen(),
        ),
      ),
    );

    expect(find.text('Custom'), findsOneWidget);
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();

    expect(find.text('Atur Durasi Timer'), findsOneWidget);
    final durationFields = find.byType(TextField);
    expect(durationFields, findsNWidgets(3));

    await tester.enterText(durationFields.at(0), '30');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('30:00'), findsOneWidget);
    expect(find.text('Custom (30 mnt)'), findsOneWidget);
  });
}
