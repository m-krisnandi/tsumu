import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

enum ReminderResult { enabled, needsAlarmPermission, failed }

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static const _channelId = 'daily_reminder';
  static const _notificationId = 0;
  static const _prefKey = 'daily_reminder_enabled';
  static const _prefHourKey = 'daily_reminder_hour';
  static const _prefMinuteKey = 'daily_reminder_minute';

  static const _androidDetails = AndroidNotificationDetails(
    _channelId,
    'Daily Reminder',
    channelDescription: 'Reminds you to review your flashcards',
    importance: Importance.high,
    priority: Priority.high,
    icon: '@mipmap/ic_launcher',
  );
  static const _notifDetails = NotificationDetails(
    android: _androidDetails,
    iOS: DarwinNotificationDetails(),
  );

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    try {
      final tzName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzName));
    } catch (_) {}

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
    _initialized = true;
  }

  Future<bool> get isEnabled async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefKey) ?? false;
  }

  Future<int> get reminderHour async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_prefHourKey) ?? 20;
  }

  Future<int> get reminderMinute async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_prefMinuteKey) ?? 0;
  }

  Future<ReminderResult> enableReminder({int hour = 20, int minute = 0}) async {
    try {
      await init();

      if (Platform.isAndroid) {
        await _android?.requestNotificationsPermission();
      } else if (Platform.isIOS) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, true);
      await prefs.setInt(_prefHourKey, hour);
      await prefs.setInt(_prefMinuteKey, minute);

      await _scheduleDailyNotification(hour, minute);

      final hh = hour.toString().padLeft(2, '0');
      final mm = minute.toString().padLeft(2, '0');
      await _plugin.show(
        99,
        'Reminder active!',
        'Daily reminder set for $hh:$mm',
        _notifDetails,
      );
      return ReminderResult.enabled;
    } catch (_) {
      return ReminderResult.failed;
    }
  }

  Future<void> disableReminder() async {
    await init();
    await _plugin.cancelAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, false);
  }

  Future<void> rescheduleIfEnabled() async {
    try {
      await init();
      final enabled = await isEnabled;
      if (!enabled) return;
      final hour = await reminderHour;
      final minute = await reminderMinute;
      await _scheduleDailyNotification(hour, minute);
    } catch (_) {}
  }

  Future<void> _scheduleDailyNotification(int hour, int minute) async {
    await _plugin.cancel(_notificationId);

    // Use DateTime (device local time) to avoid timezone detection issues
    final now = DateTime.now();
    var scheduledLocal = DateTime(now.year, now.month, now.day, hour, minute);
    if (scheduledLocal.isBefore(now)) {
      scheduledLocal = scheduledLocal.add(const Duration(days: 1));
    }
    final scheduled = tz.TZDateTime.from(scheduledLocal, tz.local);

    await _plugin.zonedSchedule(
      _notificationId,
      'Time to study!',
      'You have flashcards waiting for review',
      scheduled,
      _notifDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'daily_reminder',
    );
  }
}
