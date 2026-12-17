// lib/services/notification_service.dart
import 'dart:async';
import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// 알림 종류. 같은 종류의 알림끼리만 서로 덮어쓴다.
enum NotiKind {
  /// 위험 소리 알림
  danger(100),

  /// 음성 인식(자막) 알림
  speech(200);

  const NotiKind(this.id);

  /// 알림 ID. showAfter(1), showPeriodic(2)와 겹치지 않게 둔다.
  final int id;
}

class NotiService {
  NotiService._();
  static final NotiService I = NotiService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// 알림 탭 이벤트 스트림
  final StreamController<String?> onTap = StreamController<String?>.broadcast();

  // 위험 알림 채널: 최고 중요도, 소리·진동.
  // 채널 ID는 이미 설치된 앱의 채널 설정을 이어 쓰도록 예전 값을 그대로 둔다.
  static const AndroidNotificationDetails _dangerAndroid =
      AndroidNotificationDetails(
    'channel_main',
    '위험 소리 알림',
    channelDescription: '사이렌, 경적처럼 위험한 소리를 감지하면 알립니다',
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
  );

  // 음성 인식 알림 채널: 일반 중요도, 소리·진동 없음.
  // 진동으로 알림을 받는 사용자가 위험 알림과 헷갈리지 않게 한다.
  // 소리가 있으면 안드로이드가 진동 모드에서 소리 대신 진동을 울리므로 소리도 끈다.
  // 채널의 소리·진동 설정은 처음 만든 뒤 바뀌지 않아서 새 채널 ID를 쓴다.
  static const AndroidNotificationDetails _speechAndroid =
      AndroidNotificationDetails(
    'channel_speech_silent',
    '음성 인식 알림',
    channelDescription: '주변 사람의 말을 글자로 바꿔 알립니다',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
    playSound: false,
    enableVibration: false,
  );

  static const NotificationDetails _dangerDetails =
      NotificationDetails(android: _dangerAndroid);
  static const NotificationDetails _speechDetails =
      NotificationDetails(android: _speechAndroid);

  static NotificationDetails _detailsOf(NotiKind kind) => switch (kind) {
        NotiKind.danger => _dangerDetails,
        NotiKind.speech => _speechDetails,
      };

  /// 초기화 (main.dart에서 앱 시작 전에 호출)
  Future<void> init() async {
    tz.initializeTimeZones();

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    if (Platform.isAndroid) {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    }

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (r) => onTap.add(r.payload),
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final details = await _plugin.getNotificationAppLaunchDetails();
    if ((details?.didNotificationLaunchApp ?? false) &&
        details?.notificationResponse?.payload != null) {
      onTap.add(details!.notificationResponse!.payload);
    }
  }

  /// 즉시 알림. 같은 [kind]의 이전 알림만 새 알림으로 바뀐다.
  Future<void> showNow({
    required NotiKind kind,
    required String title,
    required String body,
    String? payload,
  }) =>
      _plugin.show(kind.id, title, body, _detailsOf(kind), payload: payload);

  /// n초 뒤 알림
  Future<void> showAfter({
    required Duration after,
    required String title,
    required String body,
    String? payload,
  }) =>
      _plugin.zonedSchedule(
        1,
        title,
        body,
        tz.TZDateTime.now(tz.local).add(after),
        _dangerDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );

  /// 주기 알림 (예: 매 1분)
  Future<void> showPeriodic({
    required String title,
    required String body,
    String? payload,
    RepeatInterval interval = RepeatInterval.everyMinute,
  }) =>
      _plugin.periodicallyShow(
        2,
        title,
        body,
        interval,
        _dangerDetails,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );

  Future<void> cancel(int id) => _plugin.cancel(id);
  Future<void> cancelAll() => _plugin.cancelAll();
}

/// 백그라운드 알림 탭 콜백
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse r) {
  // 백그라운드 진입점 - 최소 작업만
}
