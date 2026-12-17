// test/support/yamnet.dart
import 'package:freeze_app/models/events.dart';

/// 서버 JSON을 앱과 같은 경로(EventBase.fromJson)로 읽는다.
YamnetEvent fromServer(Map<String, dynamic> json) =>
    EventBase.fromJson(json) as YamnetEvent;

/// 서버(runtime.broadcast_info)가 YAMNet 판정을 앱에 보내는 메시지.
///
/// 서버는 늘 type: "event"를 넣고 danger 키는 보내지 않는다.
/// 위험으로 판단해 벨트를 울리는 소리는 event: "danger"·ms: 1500,
/// 나머지는 event: "info"·ms: 0으로 보낸다.
/// 앱이 읽지 않는 raw(YAMNet 원래 분류)는 뺐다.
Map<String, dynamic> serverYamnetJson({
  required String event,
  required String label,
  required double confidence,
  double dbfs = -30,
  int direction = -1,
}) =>
    {
      'type': 'event',
      'topic': 'public',
      'ts': 1765950000000,
      'event': event,
      'source': 'yamnet',
      'direction': direction,
      'label': label,
      'confidence': confidence,
      'dbfs': dbfs,
      'ms': event == 'danger' ? 1500 : 0,
      'angle': direction,
      'strength': 100,
    };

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
