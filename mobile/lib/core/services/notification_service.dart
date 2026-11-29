import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../../domain/entities/todo_entity.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const int dailyHabitNotificationId = 1001;
  static const int testNotificationId = 9001;
  static const int focusCompleteNotificationId = 9002;

  static const String _dailyChannelId = 'foxio_daily_habits';
  static const String _dailyChannelName = 'Pengingat Harian';
  static const String _dailyChannelDesc =
      'Pengingat rutin Mini Fox untuk habit dan task harian';

  static const String _deadlineChannelId = 'foxio_todo_deadlines';
  static const String _deadlineChannelName = 'Deadline Task';
  static const String _deadlineChannelDesc =
      'Pengingat 30 menit sebelum deadline tugas';

  static const String _generalChannelId = 'foxio_general';
  static const String _generalChannelName = 'Foxio Updates';
  static const String _generalChannelDesc =
      'Notifikasi umum dan tes pengingat Foxio';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      _initialized = true;
    } catch (_) {
      // Aman diabaikan saat dijalankan di environment test tanpa platform channel
    }
  }

  Future<bool> requestPermission() async {
    await init();
    try {
      if (kIsWeb) {
        final granted = await _plugin
            .resolvePlatformSpecificImplementation<
                WebFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
        return granted ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.android) {
        final granted = await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
        return granted ?? true;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> showTestNotification() async {
    await init();
    try {
      await _plugin.show(
        id: testNotificationId,
        title: 'Mini Fox menyapa!',
        body: 'Notifikasi Foxio aktif. Yuk selesaikan task & habit hari ini!',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _generalChannelId,
            _generalChannelName,
            channelDescription: _generalChannelDesc,
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> showFocusCompleteNotification({
    required bool isBreakFinished,
  }) async {
    await init();
    try {
      await _plugin.show(
        id: focusCompleteNotificationId,
        title: isBreakFinished
            ? 'Waktu istirahat selesai!'
            : 'Sesi fokus selesai! (+15 pts)',
        body: isBreakFinished
            ? 'Mini Fox siap menemani sesi fokus berikutnya.'
            : 'Kerja bagus! Saatnya istirahat sejenak bersama Mini Fox.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _generalChannelId,
            _generalChannelName,
            channelDescription: _generalChannelDesc,
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    } catch (_) {
      // Ignore on unsupported targets or test bindings
    }
  }

  Future<void> scheduleDailyHabitReminder({
    required int hour,
    required int minute,
  }) async {
    await init();
    if (kIsWeb) return;

    try {
      final now = DateTime.now();
      var scheduledLocal = DateTime(now.year, now.month, now.day, hour, minute);
      if (!scheduledLocal.isAfter(now)) {
        scheduledLocal = scheduledLocal.add(const Duration(days: 1));
      }

      final tzScheduled = tz.TZDateTime.from(scheduledLocal.toUtc(), tz.UTC);

      await _plugin.zonedSchedule(
        id: dailyHabitNotificationId,
        scheduledDate: tzScheduled,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _dailyChannelId,
            _dailyChannelName,
            channelDescription: _dailyChannelDesc,
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: 'Waktunya check-in bersama Mini Fox!',
        body:
            'Jangan lupa centang habit & task hari ini biar streak terus jalan.',
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      // Aman diabaikan di environment yang belum mendukung penjadwalan
    }
  }

  Future<void> cancelDailyHabitReminder() async {
    await init();
    try {
      await _plugin.cancel(id: dailyHabitNotificationId);
    } catch (_) {
      // Ignore
    }
  }

  static int todoNotificationId(String todoId) {
    return 10000 + (todoId.hashCode.abs() % 2000000000);
  }

  Future<void> scheduleTodoDeadlineReminder(TodoEntity todo) async {
    final id = todoNotificationId(todo.id);
    if (todo.deadline == null || todo.isCompleted || todo.isDeleted) {
      await cancelTodoDeadlineReminder(todo.id);
      return;
    }

    await init();
    if (kIsWeb) return;

    try {
      final now = DateTime.now();
      final deadline = todo.deadline!;
      if (!deadline.isAfter(now)) {
        await cancelTodoDeadlineReminder(todo.id);
        return;
      }

      var reminderTime = deadline.subtract(const Duration(minutes: 30));
      if (!reminderTime.isAfter(now)) {
        reminderTime = deadline;
      }

      final tzScheduled = tz.TZDateTime.from(reminderTime.toUtc(), tz.UTC);

      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: tzScheduled,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _deadlineChannelId,
            _deadlineChannelName,
            channelDescription: _deadlineChannelDesc,
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: 'Deadline mendekat: ${todo.title}',
        body: 'Selesaikan task sebelum batas waktu untuk +10 pts!',
      );
    } catch (_) {
      // Ignore on unsupported targets
    }
  }

  Future<void> cancelTodoDeadlineReminder(String todoId) async {
    await init();
    try {
      await _plugin.cancel(id: todoNotificationId(todoId));
    } catch (_) {
      // Ignore
    }
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService.instance;
});
