import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// One friendly notification a day at the chosen time, for the next seven days.
/// Opening the app plans the next seven again. Someone who stays away for a
/// week is left in peace.
class Reminder {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
          requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
    ));
    _ready = true;
  }

  /// Asks the phone for permission. False when the user says no.
  Future<bool> allow() async {
    try {
      await _init();
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return await _plugin
                .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
                ?.requestPermissions(alert: true, sound: true) ??
            false;
      }
      return await _plugin
              .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          false;
    } catch (e) {
      debugPrint('No notifications here: $e');
      return false;
    }
  }

  /// [minutes] after midnight, or -1 for off. [texts] take turns.
  Future<void> plan(int minutes, List<String> texts, {required bool skipToday}) async {
    try {
      await _init();
      await _plugin.cancelAll();
      if (minutes < 0 || texts.isEmpty) return;
      final now = DateTime.now();
      var made = 0;
      for (var i = skipToday ? 1 : 0; made < 7; i++) {
        // Built from local date parts, so a clock change does not move the hour.
        final at = DateTime(now.year, now.month, now.day + i, minutes ~/ 60, minutes % 60);
        if (!at.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          made,
          'Hanora',
          texts[at.day % texts.length],
          tz.TZDateTime.from(at, tz.UTC),
          const NotificationDetails(
            android: AndroidNotificationDetails('daily', 'Hanora'),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
        made++;
      }
    } catch (e) {
      debugPrint('Reminder not planned: $e');
    }
  }
}
