import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../core/utils/app_date_utils.dart';
import '../models/models.dart';

/// Schedules automatic Android alarms based on the user's flexible work
/// schedule (including per-day overrides: special shift, khafara, leave, overtime).
class AlarmService {
  static const String _channelId = 'masroofi_work_alarm';
  static const String _channelName = 'منبه وقت الدوام';
  static const String _channelDesc =
      'تنبيهات تلقائية قبل بداية الدوام ونهايته حسب جدولك في مصروفي';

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
    } catch (_) {
      // Gracefully ignore in test/unsupported platforms.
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
      priority: Priority.high,
      playSound: soundEnabled,
      enableVibration: vibrateEnabled,
      icon: 'ic_notification',
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
    );
    return NotificationDetails(android: android);
  }

  /// Calculates the upcoming work alarm date/time purely (easily unit-testable!).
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
      if (alarmAt.isAfter(now)) {
        return alarmAt;
      }
    }
    return null;
  }

  Future<int> syncScheduleAlarms(
    WorkScheduleConfig schedule,
    WorkAlarmConfig alarm,
  ) async {
    await init();
    if (!_initialized || defaultTargetPlatform != TargetPlatform.android) {
      return 0;
    }

    try {
      await _plugin.cancelAll();
    } catch (_) {}

    if (!alarm.enabled) return 0;

    final now = DateTime.now();
    final details = _details(
      soundEnabled: alarm.soundEnabled,
      vibrateEnabled: alarm.vibrateEnabled,
    );

    var scheduledCount = 0;
    var nextId = 1000;

    for (var i = 0; i < 14; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      final shift = schedule.resolveDay(day);
      if (!shift.isWorking) continue;

      final startAlarmAt = shift.startDateTime.subtract(
        Duration(minutes: alarm.leadMinutes),
      );
      if (startAlarmAt.isAfter(now)) {
        await _scheduleOne(
          id: nextId++,
          at: startAlarmAt,
          title: 'تذكير الدوام (${shift.type.label})',
          body:
              'دوامك يبدأ الساعة ${AppDateUtils.formatMinutesOfDay(shift.startMinutes)} — متبقي ${alarm.leadMinutes} دقيقة.',
          details: details,
        );
        scheduledCount++;
      }

      if (alarm.endShiftEnabled && shift.endDateTime.isAfter(now)) {
        await _scheduleOne(
          id: nextId++,
          at: shift.endDateTime,
          title: 'انتهى وقت الدوام',
          body:
              'عاشت إيدك! خلص شفت ${shift.type.label} (${shift.rangeLabel}). لا تنسى تسجل مصاريف اليوم.',
          details: details,
        );
        scheduledCount++;
      }
    }

    return scheduledCount;
  }

  Future<void> _scheduleOne({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required NotificationDetails details,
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
        );
      } catch (_) {}
    }
  }

  Future<bool> showTestAlarm(WorkAlarmConfig alarm) async {
    await init();
    if (!_initialized) return false;
    try {
      await _plugin.show(
        id: 9999,
        title: 'اختبار منبه مصروفي',
        body:
            'المنبه شغال بنجاح! راح ننبهك قبل بداية دوامك بـ ${alarm.leadMinutes} دقيقة.',
        notificationDetails: _details(
          soundEnabled: alarm.soundEnabled,
          vibrateEnabled: alarm.vibrateEnabled,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
