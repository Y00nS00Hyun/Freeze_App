// test/pages/main_card_kind_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:freeze_app/models/events.dart';
import 'package:freeze_app/pages/main_card_kind.dart';

import '../support/yamnet.dart';

void main() {
  final siren = fromServer({'label': '사이렌', 'confidence': 0.8});
  final safe = fromServer({'label': 'safe', 'confidence': 0.9});
  final noAudio = fromServer({'label': 'no-audio', 'confidence': 0.0});

  MainCardKind pick({
    bool holding = false,
    bool connected = true,
    bool signalLost = false,
    YamnetEvent? latest,
  }) =>
      pickMainCard(
        holding: holding,
        connected: connected,
        signalLost: signalLost,
        latest: latest,
      );

  test('연결된 뒤 아직 소리 이벤트가 없으면 "소리를 듣고 있어요"', () {
    expect(pick(), MainCardKind.listening);
  });

  test('받은 소리 판정을 보여 준다', () {
    expect(pick(latest: safe), MainCardKind.sound);
    expect(pick(latest: siren), MainCardKind.sound);
  });

  test('마지막 이벤트가 no-audio면 "소리 신호를 확인할 수 없어요"', () {
    expect(pick(latest: noAudio), MainCardKind.noSignal);
  });

  test('연결된 채로 소리 이벤트가 끊기면 마지막 판정 대신 소리 신호 없음', () {
    expect(pick(signalLost: true, latest: safe), MainCardKind.noSignal);
    expect(pick(signalLost: true, latest: siren), MainCardKind.noSignal);
    expect(pick(signalLost: true), MainCardKind.noSignal);
  });

  test('7초 유지 중인 위험 카드가 소리 신호 없음보다 먼저다', () {
    expect(
      pick(holding: true, signalLost: true, latest: safe),
      MainCardKind.heldDanger,
    );
    expect(pick(holding: true, latest: noAudio), MainCardKind.heldDanger);
  });

  test('서버 연결이 끊기면 연결 상태 카드 (유지 중인 위험 카드는 먼저)', () {
    expect(pick(connected: false), MainCardKind.connecting);
    expect(pick(connected: false, signalLost: true), MainCardKind.connecting);
    expect(pick(connected: false, holding: true), MainCardKind.heldDanger);
  });
}
