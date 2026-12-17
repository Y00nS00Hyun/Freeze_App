// test/models/danger_rule_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:freeze_app/models/danger_rule.dart';

import '../support/yamnet.dart';

void main() {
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
