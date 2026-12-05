import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'database_provider.dart';
import 'thoughts_db.dart';

/// 日历事件提醒：按事件开始日 09:00 提前 N 分钟推送本地通知。
/// 每次同步会取消旧通知并按当前数据重排，避免残留。
class ReminderService {
  ReminderService._();

  static final ReminderService instance = ReminderService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _inited = false;

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  Future<void> init() async {
    if (!_supported || _inited) return;
    try {
      tzdata.initializeTimeZones();
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {}
    try {
      const settings = InitializationSettings(
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _plugin.initialize(settings: settings);
      _inited = true;
    } catch (_) {}
  }

  /// 用户第一次设置提醒时申请系统通知权限
  Future<void> ensurePermission() async {
    await init();
    if (!_inited) return;
    try {
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, sound: true, badge: true);
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, sound: true, badge: true);
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
      }
    } catch (_) {}
  }

  /// 重新排布全部未来提醒
  Future<void> syncAll() async {
    await init();
    if (!_inited) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
    final now = DateTime.now();
    for (final meta in DataStore.instance.spaces) {
      if (!DataStore.instance.feature('module.calendar', spaceId: meta.id) ||
          !DataStore.instance.feature('calendar.reminders',
              spaceId: meta.id)) {
        continue;
      }
      try {
        final db = DataStore.instance.handleFor(meta.id).db;
        final events = await db.watchEvents().first;
        final types = await db.watchEventTypes().first;
        final statuses = await db.watchEventStatuses().first;
        final typeById = {for (final t in types) t.id: t};
        final statusById = {for (final s in statuses) s.id: s};
        for (final e in events) {
          final offset = e.remindMinutes;
          if (offset == null) continue;
          if (e.statusId != null &&
              (statusById[e.statusId]?.isDone ?? false)) {
            continue;
          }
          final date = ThoughtsDb.nextOccurrence(e, now);
          if (date == null) continue;
          final at = DateTime(date.year, date.month, date.day, 9)
              .subtract(Duration(minutes: offset));
          if (!at.isAfter(now)) continue;
          final type = typeById[e.typeId];
          await _plugin.zonedSchedule(
            id: Object.hash(meta.id, e.id) & 0x7fffffff,
            title: type?.name ?? 'Roost',
            body: e.title ?? type?.name ?? '',
            scheduledDate: tz.TZDateTime.from(at, tz.local),
            notificationDetails: const NotificationDetails(
              macOS: DarwinNotificationDetails(),
              iOS: DarwinNotificationDetails(),
              android: AndroidNotificationDetails(
                'roost_reminders',
                'Roost reminders',
                importance: Importance.high,
                priority: Priority.high,
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: e.endDate == null
                ? switch (e.recurrence) {
                    EventRecurrence.weekly =>
                      DateTimeComponents.dayOfWeekAndTime,
                    EventRecurrence.monthly =>
                      DateTimeComponents.dayOfMonthAndTime,
                    EventRecurrence.yearly => DateTimeComponents.dateAndTime,
                    EventRecurrence.none => null,
                  }
                : null,
          );
        }
        // 待办提醒：截止日当天 09:00（仅未完成且开启提醒）
        if (DataStore.instance.feature('module.todos', spaceId: meta.id)) {
          final db = DataStore.instance.handleFor(meta.id).db;
          final tasks = await db.watchTasks().first;
          for (final t in tasks) {
            if (!t.remind || t.doneAt != null || t.dueDate == null) continue;
            final date = DateTime.parse(t.dueDate!);
            final at = DateTime(date.year, date.month, date.day, 9);
            if (!at.isAfter(now)) continue;
            await _plugin.zonedSchedule(
              id: (Object.hash(meta.id, t.id, 'todo') & 0x3fffffff),
              title: 'Roost',
              body: t.title,
              scheduledDate: tz.TZDateTime.from(at, tz.local),
              notificationDetails: const NotificationDetails(
                macOS: DarwinNotificationDetails(),
                iOS: DarwinNotificationDetails(),
                android: AndroidNotificationDetails(
                  'roost_todos',
                  'Roost to-dos',
                  importance: Importance.high,
                  priority: Priority.high,
                ),
              ),
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            );
          }
        }
      } catch (_) {}
    }
  }

  Future<void> cancelAll() async {
    await init();
    if (!_inited) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
