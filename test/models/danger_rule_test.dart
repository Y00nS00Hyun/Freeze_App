// test/models/danger_rule_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:freeze_app/models/danger_rule.dart';

import '../support/yamnet.dart';

void main() {
  group('서버가 실제로 보내는 메시지 (type: "event", event: "info")', () {
    // 서버는 사이렌·경보라도 소리가 작으면(-50 dBFS 미만) 진동을 보내지 않고
    // event: "info", ms: 0으로 보낸다.
    test(
        '작은 사이렌·경보도 신뢰도 0.30 이상이면 위험이다 '
        '(벨트는 가까운 소리만 울리고, 앱은 작은 소리도 화면으로 알린다)', () {
      for (final (label, confidence) in [
        ('사이렌', 0.82),
        ('사이렌', 0.30),
        ('경보/알람', 0.75),
      ]) {
        final e = fromServer(serverYamnetJson(
          event: 'info',
          label: label,
          confidence: confidence,
          dbfs: -55,
        ));

        expect(e.event, 'info');
        expect(e.ms, 0, reason: '서버는 벨트 진동을 보내지 않는다');
        expect(DangerRule.isDanger(e), isTrue, reason: '$label $confidence');
      }
    });

    test('작은 사이렌·경보라도 신뢰도가 0.30 미만이면 위험이 아니다', () {
      for (final (label, confidence) in [('사이렌', 0.29), ('경보/알람', 0.1)]) {
        final e = fromServer(serverYamnetJson(
          event: 'info',
          label: label,
          confidence: confidence,
          dbfs: -55,
        ));

        expect(DangerRule.isDanger(e), isFalse, reason: '$label $confidence');
      }
    });

    test('"safe"와 "no-audio"는 위험이 아니다', () {
      expect(
        DangerRule.isDanger(fromServer(
          serverYamnetJson(event: 'info', label: 'safe', confidence: 0.95),
        )),
        isFalse,
      );
      expect(
        DangerRule.isDanger(fromServer(serverYamnetJson(
          event: 'info',
          label: 'no-audio',
          confidence: 0.0,
          dbfs: -120,
        ))),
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

  group('DangerRule.classify', () {
    test('서버 라벨을 위험·안전·소리 신호 없음으로 나눈다', () {
      for (final (json, status) in [
        ({'label': '사이렌', 'confidence': 0.82}, SoundStatus.danger),
        ({'label': '경보/알람', 'confidence': 0.75}, SoundStatus.danger),
        ({'label': 'safe', 'confidence': 0.95}, SoundStatus.safe),
        ({'label': '사이렌', 'confidence': 0.1}, SoundStatus.safe),
        ({'label': 'no-audio', 'confidence': 1.0}, SoundStatus.noSignal),
      ]) {
        expect(DangerRule.classify(fromServer(json)), status, reason: '$json');
      }
    });

    // no-audio는 조용하다는 뜻이 아니라 서버가 소리 분석에 실패했다는 뜻이다.
    test('"no-audio"는 신뢰도와 상관없이 안전이 아니라 소리 신호 없음이다', () {
      for (final conf in [1.0, 0.5, 0.29, 0.0]) {
        final e = fromServer({'label': 'no-audio', 'confidence': conf});

        expect(DangerRule.classify(e), SoundStatus.noSignal, reason: '$conf');
        expect(DangerRule.isDanger(e), isFalse, reason: '$conf');
      }
      expect(
        DangerRule.classify(yam('no-audio', confidence: null)),
        SoundStatus.noSignal,
      );
    });

    test('대소문자·공백·따옴표가 달라도 no-audio로 읽는다', () {
      for (final label in [
        'NO-AUDIO',
        ' no-audio ',
        '"no-audio"',
        '{"label": "no-audio"}',
      ]) {
        expect(
          DangerRule.classify(yam(label)),
          SoundStatus.noSignal,
          reason: label,
        );
      }
    });

    test('서버가 event: danger로 보냈으면 no-audio보다 위험이 먼저다', () {
      final e = fromServer({'event': 'danger', 'label': 'no-audio', 'ms': 1500});

      expect(DangerRule.classify(e), SoundStatus.danger);
    });

    test('isDanger는 classify가 위험일 때만 true다', () {
      for (final e in [
        yam('Siren'),
        yam('safe'),
        yam('no-audio'),
        yam('Speech'),
        yam('Siren', confidence: 0.2),
        yam('horn', danger: false),
        yam('사이렌', confidence: null, danger: true),
      ]) {
        expect(
          DangerRule.isDanger(e),
          DangerRule.classify(e) == SoundStatus.danger,
          reason: e.label,
        );
      }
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
