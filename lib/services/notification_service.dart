import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    if (!Platform.isAndroid && !Platform.isIOS) {
      throw UnsupportedError('Reminders are supported on Android and iOS.');
    }

    tz.initializeTimeZones();

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await _plugin.initialize(settings: settings);

    _initialized = true;
  }

  Future<void> requestPermissions() async {
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      final allowed = await android?.requestNotificationsPermission();

      if (allowed == false) {
        throw StateError('Notification permission denied.');
      }

      final exactAllowed = await android?.requestExactAlarmsPermission();

      if (exactAllowed == false) {
        throw StateError('Exact alarm permission denied.');
      }
    }

    if (Platform.isIOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();

      final allowed = await ios?.requestPermissions(alert: true, sound: true);

      if (allowed == false) {
        throw StateError('Notification permission denied.');
      }
    }
  }

  int notificationId(String itemId) {
    const ids = {
      'ACM-01': 1,
      'TRI-01': 2,
      'MIC-01': 3,
      'LPT-01': 4,
      'AUD-01': 5,
      'GIM-01': 6,
    };

    if (ids.containsKey(itemId)) {
      return ids[itemId]!;
    }

    if (itemId.startsWith('KIT-')) {
      return 1000 + int.parse(itemId.substring(4));
    }

    throw StateError('Unknown equipment ID.');
  }

  Future<void> scheduleReminder({
    required String itemId,
    required String itemName,
    required DateTime dueDateTime,
    required bool demoMode,
  }) async {
    await initialize();
    await requestPermissions();

    final reminderTime = demoMode
        ? DateTime.now().add(const Duration(seconds: 30))
        : dueDateTime.subtract(const Duration(hours: 1));

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'loan_reminders',
        'Loan reminders',
        channelDescription: 'Equipment return reminders',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      id: notificationId(itemId),
      title: 'Equipment loan reminder',
      body: demoMode
          ? 'Demo reminder: $itemName'
          : '$itemName is due in one hour.',
      scheduledDate: tz.TZDateTime.from(reminderTime, tz.UTC),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  Future<void> cancelReminder(String itemId) async {
    await initialize();

    await _plugin.cancel(id: notificationId(itemId));
  }
}
