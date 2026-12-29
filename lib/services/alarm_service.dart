import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../core/utils/app_date_utils.dart';
import '../models/models.dart';

/// Reliable Android alarm scheduler supporting:
/// 1) Standard Alarm Clock items (`SimpleAlarm`): once-only OR repeating forever
///    on selected weekdays via `DateTimeComponents.dayOfWeekAndTime`.
/// 2) Optional secondary shift-start / shift-end reminders.
class AlarmService {
  static const String _channelId = 'masroofi_alarm_clock_v2';
  static const String _channelName = 'منبه مصروفي';
  static const String _channelDesc =
      'منبهات يومية وأسبوعية وتذكيرات الدوام في تطبيق مصروفي';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _tzReady = false;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      if (!_tzReady) {
        tz_data.initializeTimeZones();
        try {
          tz.setLocalLocation(tz.getLocation('Asia/Baghdad'));
        } catch (_) {
          tz.setLocalLocation(tz.UTC);
        }
        _tzReady = true;
      }

      const androidInit = AndroidInitializationSettings('ic_notification');
      const initSettings = InitializationSettings(android: androidInit);
      await _plugin.initialize(settings: initSettings);
      _initialized = true;
    } catch (_) {}
  }

  Future<bool> areNotificationsEnabled() async {
    await init();
    if (!_initialized || defaultTargetPlatform != TargetPlatform.android) {
      return true;
    }
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.areNotificationsEnabled() ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<bool> requestPermissions() async {
    await init();
    if (!_initialized || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final notifOk = await android?.requestNotificationsPermission() ?? true;
      try {
        await android?.requestExactAlarmsPermission();
      } catch (_) {}
      return notifOk;
    } catch (_) {
      return false;
    }
  }

  NotificationDetails _details({
    required bool soundEnabled,
    required bool vibrateEnabled,
  }) {
    final android = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.max,
      priority: Priority.max,
      playSound: soundEnabled,
      enableVibration: vibrateEnabled,
      fullScreenIntent: true,
      icon: 'ic_notification',
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      visibility: NotificationVisibility.public,
      ticker: 'منبه مصروفي',
    );
    return NotificationDetails(android: android);
  }

  /// Stable positive 31-bit notification ID per alarm & slot.
  static int _notifId(String alarmId, int slot) {
    var hash = 0;
    for (var i = 0; i < alarmId.length; i++) {
      hash = ((hash * 31) + alarmId.codeUnitAt(i)) & 0x0FFFFFF;
    }
    return 10000 + ((hash % 100000) * 10) + (slot % 10);
  }

  /// Finds the soonest active alarm across all `SimpleAlarm` items.
  static ({SimpleAlarm alarm, DateTime at})? computeNextAlarm(
    List<SimpleAlarm> alarms, {
    WorkScheduleConfig? schedule,
    DateTime? from,
  }) {
    final now = from ?? DateTime.now();
    SimpleAlarm? bestAlarm;
    DateTime? bestAt;
    for (final a in alarms) {
      final next = a.nextFireTime(from: now, schedule: schedule);
      if (next == null) continue;
      if (bestAt == null || next.isBefore(bestAt)) {
        bestAt = next;
        bestAlarm = a;
      }
    }
    if (bestAlarm == null || bestAt == null) return null;
    return (alarm: bestAlarm, at: bestAt);
  }

  /// Backward-compatible helper for optional secondary shift reminders.
  static DateTime? computeNextStartAlarm(
    WorkScheduleConfig schedule,
    WorkAlarmConfig alarm, {
    DateTime? from,
  }) {
    if (!alarm.enabled) return null;
    final now = from ?? DateTime.now();
    for (var i = 0; i < 30; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      final shift = schedule.resolveDay(day);
      if (!shift.isWorking) continue;
      final alarmAt = shift.startDateTime.subtract(
        Duration(minutes: alarm.leadMinutes),
      );
      if (alarmAt.isAfter(now)) return alarmAt;
    }
    return null;
  }

  Future<int> syncAllAlarms({
    required List<SimpleAlarm> alarms,
    required WorkScheduleConfig schedule,
    required WorkAlarmConfig shiftReminder,
  }) async {
    await init();
    if (!_initialized || defaultTargetPlatform != TargetPlatform.android) {
      return 0;
    }

    try {
      await _plugin.cancelAll();
    } catch (_) {}

    final now = DateTime.now();
    var count = 0;

    // 1) Schedule standard user alarms (SimpleAlarm)
    for (final alarm in alarms) {
      if (!alarm.enabled) continue;
      final details = _details(
        soundEnabled: alarm.soundEnabled,
        vibrateEnabled: alarm.vibrateEnabled,
      );
      final timeStr = AppDateUtils.formatTime12h(alarm.hour, alarm.minute);

      if (alarm.repeatWeekdays.isEmpty) {
        // One-shot alarm
        var fireAt = DateTime(
          now.year,
          now.month,
          now.day,
          alarm.hour,
          alarm.minute,
        );
        if (!fireAt.isAfter(now)) {
          fireAt = fireAt.add(const Duration(days: 1));
        }
        await _scheduleOne(
          id: _notifId(alarm.id, 0),
          at: fireAt,
          title: alarm.label,
          body: 'الساعة الآن $timeStr — منبه مصروفي',
          details: details,
        );
        count++;
      } else {
        // Repeating weekly alarms (indefinite!)
        for (final wd in alarm.repeatWeekdays) {
          var nextDay = DateTime(
            now.year,
            now.month,
            now.day,
            alarm.hour,
            alarm.minute,
          );
          while (nextDay.weekday != wd || !nextDay.isAfter(now)) {
            nextDay = nextDay.add(const Duration(days: 1));
          }
          await _scheduleOne(
            id: _notifId(alarm.id, wd),
            at: nextDay,
            title: alarm.label,
            body:
                '${AppDateUtils.weekdayFull(wd)} • الساعة $timeStr — منبه مصروفي',
            details: details,
            matchComponents: DateTimeComponents.dayOfWeekAndTime,
          );
          count++;
        }
      }
    }

    // 2) Optional secondary shift start/end reminders (disabled by default)
    if (shiftReminder.enabled) {
      final details = _details(
        soundEnabled: shiftReminder.soundEnabled,
        vibrateEnabled: shiftReminder.vibrateEnabled,
      );
      var shiftId = 500000;
      for (var i = 0; i < 14; i++) {
        final day = DateTime(now.year, now.month, now.day + i);
        final shift = schedule.resolveDay(day);
        if (!shift.isWorking) continue;
        final startAt = shift.startDateTime.subtract(
          Duration(minutes: shiftReminder.leadMinutes),
        );
        if (startAt.isAfter(now)) {
          await _scheduleOne(
            id: shiftId++,
            at: startAt,
            title: 'تذكير الدوام (${shift.type.label})',
            body:
                'يبدأ دوامك الساعة ${AppDateUtils.formatMinutesOfDay(shift.startMinutes)} — متبقي ${shiftReminder.leadMinutes} دقيقة.',
            details: details,
          );
          count++;
        }
        if (shiftReminder.endShiftEnabled && shift.endDateTime.isAfter(now)) {
          await _scheduleOne(
            id: shiftId++,
            at: shift.endDateTime,
            title: 'انتهى وقت الدوام',
            body:
                'خلص شفت ${shift.type.label} (${shift.rangeLabel}). لا تنسى تسجل مصاريف اليوم.',
            details: details,
          );
          count++;
        }
      }
    }

    return count;
  }

  Future<void> _scheduleOne({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required NotificationDetails details,
    DateTimeComponents? matchComponents,
  }) async {
    final tzAt = tz.TZDateTime.from(at, tz.local);
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzAt,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: matchComponents,
      );
    } catch (_) {
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: tzAt,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: matchComponents,
        );
      } catch (_) {}
    }
  }

  Future<bool> showTestAlarm({
    bool soundEnabled = true,
    bool vibrateEnabled = true,
  }) async {
    await init();
    if (!_initialized) return false;
    try {
      await _plugin.show(
        id: 999999,
        title: 'اختبار منبه مصروفي',
        body: 'المنبه يعمل بنجاح وصوته مضبوط!',
        notificationDetails: _details(
          soundEnabled: soundEnabled,
          vibrateEnabled: vibrateEnabled,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
