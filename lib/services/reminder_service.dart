import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class ReminderService {
  static final plugin = FlutterLocalNotificationsPlugin();
  static Future<void> initialize() async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Tehran'));
    const settings = InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher'));
    await plugin.initialize(settings);
  }
  static Future<void> schedule(int hour, int minute) async {
    final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    await plugin.zonedSchedule(1, 'زمان شکرگزاری 🌱', 'چند دقیقه برای دیدن خوبی‌های امروز وقت بگذار.', next, const NotificationDetails(android: AndroidNotificationDetails('daily_gratitude', 'یادآوری شکرگزاری', channelDescription: 'یادآوری روزانه برای ثبت شکرگزاری', importance: Importance.high, priority: Priority.high)), androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, matchDateTimeComponents: DateTimeComponents.time);
  }
  static Future<void> cancel() => plugin.cancel(1);
}
