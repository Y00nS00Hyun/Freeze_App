// test/support/yamnet.dart
import 'package:freeze_app/models/events.dart';

/// 테스트용 YAMNet 이벤트
YamnetEvent yam(
  String label, {
  double confidence = 0.9,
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
