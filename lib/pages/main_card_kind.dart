// lib/pages/main_card_kind.dart
import '../models/danger_rule.dart';
import '../models/events.dart';

/// 메인 화면 위쪽 카드에 무엇을 보여 줄지
enum MainCardKind {
  /// 7초 동안 유지 중인 위험 카드
  heldDanger,

  /// 서버에 연결하는 중 ("연결 중...")
  connecting,

  /// 소리 신호를 확인할 수 없음 ("소리 신호를 확인할 수 없어요")
  noSignal,

  /// 마지막으로 받은 소리 판정 (위험 또는 안전)
  sound,

  /// 연결됐고 아직 소리 이벤트가 없음 ("소리를 듣고 있어요")
  listening,
}

/// 메인 카드를 고른다. 위에 있는 조건일수록 먼저다.
///
/// 1. 유지 중인 위험 카드가 있으면 남은 시간까지 그것을 보여 준다.
/// 2. 서버 연결이 끊겼으면 연결 상태 카드를 보여 준다.
/// 3. 연결된 채로 소리 이벤트가 끊겼으면([signalLost]) 소리 신호 없음.
///    마지막 판정이 안전이었어도 지금도 안전한지는 알 수 없다.
/// 4. 아직 소리 이벤트를 받지 못했으면 듣는 중 카드를 보여 준다.
/// 5. 마지막 이벤트가 no-audio면 소리 신호 없음, 아니면 그 판정을 보여 준다.
MainCardKind pickMainCard({
  required bool holding,
  required bool connected,
  required bool signalLost,
  required YamnetEvent? latest,
}) {
  if (holding) return MainCardKind.heldDanger;
  if (!connected) return MainCardKind.connecting;
  if (signalLost) return MainCardKind.noSignal;
  if (latest == null) return MainCardKind.listening;
  if (DangerRule.classify(latest) == SoundStatus.noSignal) {
    return MainCardKind.noSignal;
  }
  return MainCardKind.sound;
}
