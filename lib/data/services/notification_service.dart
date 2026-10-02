import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'db_service.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _hourKey = 'daily_report_hour';
  static const _minuteKey = 'daily_report_minute';

  static Future<void> init() async {
    tz.initializeTimeZones();
    await _plugin.initialize(const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  static Future<TimeOfDay> getReportTime() async {
    final prefs = await SharedPreferences.getInstance();
    return TimeOfDay(hour: prefs.getInt(_hourKey) ?? 21, minute: prefs.getInt(_minuteKey) ?? 0);
  }

  static Future<void> saveReportTime(TimeOfDay time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_hourKey, time.hour);
    await prefs.setInt(_minuteKey, time.minute);
    await scheduleDailyReport(time);
  }

  static Future<void> scheduleDailyReport(TimeOfDay time) async {
    await _plugin.cancel(100);
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, time.hour, time.minute);
    if (!scheduled.isAfter(now)) scheduled = scheduled.add(const Duration(days: 1));
    final tasks = await DBService.isar.tasks.where().findAll();
    final done = tasks.where((task) => task.isCompleted).length;
    final body = tasks.isEmpty ? 'لا توجد مهام مسجلة اليوم.' : 'أنجزت $done من ${tasks.length} مهمة اليوم.';
    await _plugin.zonedSchedule(
      100,
      'تقرير ذاكر',
      body,
      scheduled,
      const NotificationDetails(android: AndroidNotificationDetails('daily_report', 'التقرير اليومي', channelDescription: 'تقارير الدراسة اليومية', importance: Importance.high, priority: Priority.high)),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> testReport() async {
    final tasks = await DBService.isar.tasks.where().findAll();
    final done = tasks.where((task) => task.isCompleted).length;
    await _plugin.show(101, 'تقرير ذاكر', 'أنجزت $done من ${tasks.length} مهمة.', const NotificationDetails(android: AndroidNotificationDetails('daily_report', 'التقرير اليومي', channelDescription: 'تقارير الدراسة اليومية', importance: Importance.high, priority: Priority.high)));
  }
}
