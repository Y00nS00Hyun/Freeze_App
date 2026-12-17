// test/utils/cooldown_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:freeze_app/models/danger_rule.dart';
import 'package:freeze_app/utils/cooldown.dart';

import '../support/yamnet.dart';

void main() {
  const window = Duration(seconds: 3);
  final t0 = DateTime(2026, 12, 17, 9);
  DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

  group('Cooldown', () {
    test('같은 키는 3초 안에 막히고, 3초가 지나면 다시 통과한다', () {
      final c = Cooldown(window);

      expect(c.allow('사이렌', now: at(0)), isTrue);
      expect(c.allow('사이렌', now: at(1000)), isFalse);
      expect(c.allow('사이렌', now: at(2999)), isFalse);
      expect(c.allow('사이렌', now: at(3000)), isTrue);
    });

    test('막힌 호출은 쿨다운을 늘리지 않는다', () {
      final c = Cooldown(window);

      expect(c.allow('사이렌', now: at(0)), isTrue);
      expect(c.allow('사이렌', now: at(2500)), isFalse);
      // 마지막으로 통과한 0초 기준으로 3초가 지났으므로 통과한다.
      expect(c.allow('사이렌', now: at(3000)), isTrue);
    });

    test('다른 키는 서로 막지 않는다', () {
      final c = Cooldown(window);

      expect(c.allow('사이렌', now: at(0)), isTrue);
      expect(c.allow('경보/알람', now: at(500)), isTrue);
    });

    test('다른 키가 사이에 끼어도(A → B → A) A의 쿨다운은 유지된다', () {
      final c = Cooldown(window);

      expect(c.allow('사이렌', now: at(0)), isTrue);
      expect(c.allow('경보/알람', now: at(1000)), isTrue);
      expect(c.allow('사이렌', now: at(2000)), isFalse);
    });

    test('기기 시계가 뒤로 가도 알림을 막지 않는다', () {
      final c = Cooldown(window);

      expect(c.allow('사이렌', now: at(0)), isTrue);
      final rewound = t0.subtract(const Duration(minutes: 10));
      expect(c.allow('사이렌', now: rewound), isTrue);
    });
  });

  group('위험 알림 쿨다운 키 (DangerRule.notiKey)', () {
    test('ms(진동 시간)가 0이든 1500이든 같은 소리면 같은 키다', () {
      expect(
        DangerRule.notiKey(yam('사이렌', ms: 0)),
        DangerRule.notiKey(yam('사이렌', ms: 1500)),
      );
    });

    test('신뢰도가 달라도 같은 소리면 같은 키다', () {
      expect(
        DangerRule.notiKey(yam('사이렌', confidence: 0.4)),
        DangerRule.notiKey(yam('사이렌', confidence: 0.9)),
      );
    });

    test('대소문자·따옴표·JSON 문자열 차이는 같은 키로 본다', () {
      final keys = {
        DangerRule.notiKey(yam('Siren')),
        DangerRule.notiKey(yam('siren')),
        DangerRule.notiKey(yam('"Siren"')),
        DangerRule.notiKey(yam('{"label": "Siren", "conf": 0.8}')),
      };

      expect(keys, hasLength(1));
    });

    test('다른 소리는 다른 키다', () {
      expect(
        DangerRule.notiKey(yam('사이렌')),
        isNot(DangerRule.notiKey(yam('경보/알람'))),
      );
    });
  });

  group('서버 메시지로 본 위험 알림 쿨다운', () {
    bool notify(Cooldown c, Map<String, dynamic> json, int ms) =>
        c.allow(DangerRule.notiKey(fromServer(json)), now: at(ms));

    test('같은 소리가 ms 0과 1500을 오가며 와도 3초에 한 번만 알린다', () {
      final c = Cooldown(window);
      final messages = <Map<String, dynamic>>[
        {'label': '사이렌', 'confidence': 0.80, 'ms': 1500},
        {'label': '사이렌', 'confidence': 0.82, 'ms': 0},
        {'label': '사이렌', 'confidence': 0.85, 'ms': 1500},
        {'label': '사이렌', 'confidence': 0.81, 'ms': 0},
      ];

      final notified = [
        for (var i = 0; i < messages.length; i++)
          notify(c, messages[i], i * 700),
      ];

      expect(notified, [true, false, false, false]);
      expect(notify(c, messages[1], 3000), isTrue);
    });

    test('다른 소리는 쿨다운 중이어도 바로 알린다', () {
      final c = Cooldown(window);

      expect(
        notify(c, {'label': '사이렌', 'confidence': 0.8, 'ms': 1500}, 0),
        isTrue,
      );
      expect(
        notify(c, {'label': '경보/알람', 'confidence': 0.8, 'ms': 1500}, 500),
        isTrue,
      );
    });
  });
}
