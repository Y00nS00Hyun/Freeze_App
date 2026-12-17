// test/models/danger_rule_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:freeze_app/models/danger_rule.dart';

import '../support/yamnet.dart';

void main() {
  group('서버가 실제로 보내는 메시지 (danger 없이 label·confidence만)', () {
    test('"사이렌"과 "경보/알람"은 위험이다', () {
      expect(
        DangerRule.isDanger(fromServer({'label': '사이렌', 'confidence': 0.82})),
        isTrue,
      );
      expect(
        DangerRule.isDanger(fromServer({'label': '경보/알람', 'confidence': 0.75})),
        isTrue,
      );
    });

    test('"safe"와 "no-audio"는 위험이 아니다', () {
      expect(
        DangerRule.isDanger(fromServer({'label': 'safe', 'confidence': 0.95})),
        isFalse,
      );
      expect(
        DangerRule.isDanger(fromServer({'label': 'no-audio', 'confidence': 1.0})),
        isFalse,
      );
    });

    test('위험 라벨이어도 신뢰도가 0.30 미만이면 위험이 아니다', () {
      expect(
        DangerRule.isDanger(fromServer({'label': '사이렌', 'confidence': 0.29})),
        isFalse,
      );
      expect(
        DangerRule.isDanger(fromServer({'label': '경보/알람', 'confidence': 0.1})),
        isFalse,
      );
    });
  });

  group('서버가 event: "danger"를 보낸 경우', () {
    test('신뢰도가 0.30보다 낮아도 위험이다 (서버는 0.10만 넘어도 진동을 보낸다)', () {
      for (final conf in [0.15, 0.0]) {
        final e = fromServer({
          'event': 'danger',
          'label': '사이렌',
          'confidence': conf,
          'ms': 1500,
        });

        expect(DangerRule.isDanger(e), isTrue, reason: 'confidence $conf');
      }
    });

    test('신뢰도 값이 없어도 위험이다', () {
      final e = fromServer({'event': 'danger', 'label': '사이렌', 'ms': 1500});

      expect(e.confidence, isNull);
      expect(DangerRule.isDanger(e), isTrue);
    });

    test('event 값은 대소문자를 가리지 않는다', () {
      final e = fromServer(
        {'event': 'Danger', 'label': '사이렌', 'confidence': 0.15},
      );

      expect(DangerRule.isDanger(e), isTrue);
    });

    test('event가 danger가 아니면 지금처럼 신뢰도 0.30 기준을 쓴다', () {
      expect(
        DangerRule.isDanger(fromServer({'label': '사이렌', 'confidence': 0.15})),
        isFalse,
      );
      expect(
        DangerRule.isDanger(
          fromServer({'event': 'yamnet', 'label': '사이렌', 'confidence': 0.15}),
        ),
        isFalse,
      );
    });
  });

  group('DangerRule.isDanger', () {
    test('서버 판단이 없으면 비위험 키워드가 없는 라벨을 위험으로 본다', () {
      for (final label in ['Siren', 'Car horn', 'Fire alarm', '사이렌']) {
        expect(DangerRule.isDanger(yam(label)), isTrue, reason: label);
      }
    });

    test('음성·노래·무음·안전 라벨은 위험이 아니다', () {
      for (final label in [
        'Speech',
        'Child speech, kid speaking',
        'Conversation',
        'Narration, monologue',
        'Male singing',
        'Silence',
        'safe',
        'SAFE',
        '안전',
      ]) {
        expect(DangerRule.isDanger(yam(label)), isFalse, reason: label);
      }
    });

    test('신뢰도 0.30 미만은 위험이 아니고 0.30부터 위험이다', () {
      expect(DangerRule.isDanger(yam('Siren', confidence: 0.29)), isFalse);
      expect(DangerRule.isDanger(yam('Siren', confidence: 0.30)), isTrue);
    });

    test('서버가 보낸 danger 값이 라벨 키워드보다 우선한다', () {
      expect(DangerRule.isDanger(yam('Speech', danger: true)), isTrue);
      expect(DangerRule.isDanger(yam('Siren', danger: false)), isFalse);
      expect(DangerRule.isDanger(yam('horn', danger: false)), isFalse);
    });

    test('서버가 danger: true를 보내도 신뢰도가 0.30 미만이면 위험이 아니다', () {
      expect(
        DangerRule.isDanger(yam('Siren', confidence: 0.2, danger: true)),
        isFalse,
      );
    });
  });

  group('신뢰도 값이 없을 때(null)와 0을 구분한다', () {
    test('서버가 danger: true를 보냈고 신뢰도 값이 없으면 위험이다', () {
      expect(
        DangerRule.isDanger(yam('사이렌', confidence: null, danger: true)),
        isTrue,
      );
    });

    test('서버가 danger: true를 보냈어도 신뢰도 값이 0이면 위험이 아니다', () {
      expect(
        DangerRule.isDanger(yam('사이렌', confidence: 0, danger: true)),
        isFalse,
      );
    });

    test('서버가 danger: false를 보냈으면 신뢰도 값이 없어도 위험이 아니다', () {
      expect(
        DangerRule.isDanger(yam('사이렌', confidence: null, danger: false)),
        isFalse,
      );
    });

    test('서버 판단도 신뢰도 값도 없으면 라벨만으로 위험이라고 하지 않는다', () {
      expect(DangerRule.isDanger(yam('사이렌', confidence: null)), isFalse);
    });

    test('서버 JSON에 신뢰도 키가 없으면 0이 아니라 "값 없음"으로 읽는다', () {
      final noConf = fromServer({'label': '사이렌', 'danger': true});
      final zeroConf =
          fromServer({'label': '사이렌', 'danger': true, 'confidence': 0});

      expect(noConf.confidence, isNull);
      expect(zeroConf.confidence, 0.0);
      expect(DangerRule.isDanger(noConf), isTrue);
      expect(DangerRule.isDanger(zeroConf), isFalse);
    });
  });

  group('DangerRule.normalizeLabel', () {
    test('JSON 문자열에서 label 값을 꺼낸다', () {
      expect(
        DangerRule.normalizeLabel('{"label": "Siren", "conf": 0.8}'),
        'Siren',
      );
    });

    test('앞뒤 공백과 감싼 따옴표를 지운다', () {
      expect(DangerRule.normalizeLabel('  Siren  '), 'Siren');
      expect(DangerRule.normalizeLabel('"Siren"'), 'Siren');
      expect(DangerRule.normalizeLabel("'Car horn'"), 'Car horn');
    });

    test('JSON으로 읽을 수 없으면 그대로 둔다', () {
      expect(DangerRule.normalizeLabel('{broken'), '{broken');
      expect(DangerRule.normalizeLabel(''), '');
    });
  });
}
