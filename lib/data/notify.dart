// 매일 아침 오늘의 운세 알림 (인터넷 없이 기기 안에서 울림)
// 일진은 날마다 바뀌므로 앞으로 7일 치를 미리 계산해 예약하고, 앱을 열 때마다 다시 채운다.
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../content/copy.dart';
import '../content/reading.dart';
import '../engine/saju.dart';
import 'store.dart';

class DailyNotifier {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _inited = false;

  static Future<void> _init() async {
    if (_inited || kIsWeb) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    _inited = true;
  }

  static Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await _init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? true;
  }

  /// store.notifyHour 기준으로 7일 치 예약 (없으면 모두 취소)
  static Future<void> reschedule(AppStore store) async {
    if (kIsWeb) return;
    await _init();
    await _plugin.cancelAll();
    final hour = store.notifyHour;
    if (hour == null || store.profiles.isEmpty) return;
    final p = store.profiles.last; // 처음 등록한 손님(본인) 기준
    final seoul = tz.getLocation('Asia/Seoul');
    final now = tz.TZDateTime.now(seoul);
    final rb = ReadingBuilder(Copy.instance, calculateSaju(p.birth), name: p.name, year: targetYearOf(DateTime.now()));
    final name = rb.displayName;
    for (var i = 0; i < 7; i++) {
      var at = tz.TZDateTime(seoul, now.year, now.month, now.day, hour).add(Duration(days: i));
      if (at.isBefore(now)) continue;
      final t = rb.today(at.toUtc());
      await _plugin.zonedSchedule(
        id: 100 + i,
        scheduledDate: at,
        title: '$name님, 오늘의 기운은 \'${t.keyword}\'',
        body: t.text,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails('daily_fortune', '오늘의 운세',
              channelDescription: '매일 아침 무이가 전하는 오늘의 운세', importance: Importance.defaultImportance),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
