import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Local notifications using flutter_local_notifications.
///
/// Two working paths are provided:
///  * [showReadingReminder] - shows a reminder notification immediately.
///  * [scheduleDailyReminder] - uses periodicallyShow() to repeat the
///    reminder every day. This avoids needing the timezone package
///    and exact-alarm setup that zonedSchedule() requires; the
///    trade-off is the reminder fires roughly every 24 hours from
///    when it was scheduled, not at an exact clock time.
///  * [cancelReminders] - cancels scheduled reminders.
class NotificationService {
  NotificationService._internal();
  static final NotificationService instance = NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _immediateId = 1;
  static const int _dailyId = 2;

  Future<void> initialize() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(initSettings);

    // Android 13+ needs the runtime notification permission.
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
  }

  NotificationDetails _details() {
    const androidDetails = AndroidNotificationDetails(
      'reading_reminders',
      'Reading Reminders',
      channelDescription: 'Reminders to continue reading your PDFs',
      importance: Importance.high,
      priority: Priority.high,
    );
    return const NotificationDetails(android: androidDetails);
  }

  Future<void> showReadingReminder() async {
    await _plugin.show(
      _immediateId,
      'Reading Reminder',
      'Continue reading your PDF from where you left off.',
      _details(),
    );
  }

  Future<void> scheduleDailyReminder() async {
    await _plugin.periodicallyShow(
      _dailyId,
      'Daily Reading Reminder',
      'Open PDF Reader and continue your last document.',
      RepeatInterval.daily,
      _details(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> cancelReminders() async {
    await _plugin.cancel(_dailyId);
    await _plugin.cancel(_immediateId);
  }
}
