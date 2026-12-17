// test/support/yamnet.dart
import 'package:freeze_app/models/events.dart';

/// 서버 JSON을 앱과 같은 경로(EventBase.fromJson)로 읽는다.
YamnetEvent fromServer(Map<String, dynamic> json) =>
    EventBase.fromJson(json) as YamnetEvent;

/// 테스트용 YAMNet 이벤트. 신뢰도 값이 없는 경우는 `confidence: null`로 만든다.
YamnetEvent yam(
  String label, {
  double? confidence = 0.9,
  bool? danger,
  int? ms,
}) =>
    YamnetEvent(
      event: 'yamnet',
      source: 'yamnet',
      label: label,
      confidence: confidence,
      danger: danger,
      ms: ms,
    );
