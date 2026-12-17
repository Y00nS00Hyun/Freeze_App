// test/widgets/yamnet_card_test.dart
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freeze_app/models/danger_rule.dart';
import 'package:freeze_app/models/events.dart';
import 'package:freeze_app/widgets/yamnet_card.dart';

import '../support/yamnet.dart';

Future<void> pumpCard(WidgetTester tester, YamnetEvent event) {
  return tester.pumpWidget(
    MaterialApp(home: Scaffold(body: YamnetCard(event: event))),
  );
}

void main() {
  testWidgets('위험 소리는 "위험 감지"와 라벨을 보여 준다', (tester) async {
    await pumpCard(tester, yam('Siren', confidence: 0.8));

    expect(find.text('위험 감지'), findsOneWidget);
    expect(find.text('Siren'), findsOneWidget);
  });

  // 서버가 실제로 보내는 라벨 (danger 없이 label·confidence만)
  testWidgets('"사이렌"·"경보/알람"은 "위험 감지"와 라벨을 그대로 보여 준다', (tester) async {
    for (final label in ['사이렌', '경보/알람']) {
      await pumpCard(tester, fromServer({'label': label, 'confidence': 0.8}));

      expect(find.text('위험 감지'), findsOneWidget, reason: label);
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('"safe"는 "안전 상태"로 보여 준다', (tester) async {
    await pumpCard(tester, fromServer({'label': 'safe', 'confidence': 0.9}));

    expect(find.text('안전 상태'), findsOneWidget);
    expect(find.text('위험 감지'), findsNothing);
  });

  // no-audio는 조용하다는 뜻이 아니라 서버가 소리 분석에 실패했다는 뜻이다.
  testWidgets('"no-audio"는 "안전" 대신 "소리 신호를 확인할 수 없어요"', (tester) async {
    for (final conf in [0.9, 0.0]) {
      await pumpCard(
        tester,
        fromServer({'label': 'no-audio', 'confidence': conf}),
      );

      expect(
        find.text('소리 신호를 확인할 수 없어요'),
        findsOneWidget,
        reason: 'confidence $conf',
      );
      expect(find.text('안전 상태'), findsNothing, reason: 'confidence $conf');
      expect(find.text('안전'), findsNothing, reason: 'confidence $conf');
      expect(find.text('위험 감지'), findsNothing, reason: 'confidence $conf');
    }
  });

  // 예전에는 카드가 알림과 다른 기준을 써서, 아래 경우 알림은 안 가는데
  // 화면만 위험으로 보였다.
  final notDanger = <String, YamnetEvent>{
    '음성 라벨': yam('Speech'),
    '신뢰도 0.30 미만 경적': yam('Car horn', confidence: 0.2),
    '서버가 위험 아님으로 보낸 horn': yam('horn', danger: false),
  };
  notDanger.forEach((name, event) {
    testWidgets('$name은 "안전 상태"로 보여 준다', (tester) async {
      await pumpCard(tester, event);

      expect(find.text('안전 상태'), findsOneWidget);
      expect(find.text('위험 감지'), findsNothing);
    });
  });

  testWidgets('카드의 위험 표시는 DangerRule.isDanger와 항상 같다', (tester) async {
    final events = [
      yam('Siren'),
      yam('Speech'),
      yam('안전'),
      yam('safe'),
      yam('Car horn', confidence: 0.2),
      yam('horn', danger: false),
      yam('Speech', danger: true),
      yam('{"label": "Siren", "conf": 0.9}'),
      yam('사이렌', confidence: null, danger: true),
      yam('사이렌', confidence: 0, danger: true),
      yam('사이렌', confidence: null),
    ];

    for (final e in events) {
      await pumpCard(tester, e);
      final shownAsDanger = find.text('위험 감지').evaluate().isNotEmpty;
      expect(shownAsDanger, DangerRule.isDanger(e), reason: e.label);
    }
  });

  testWidgets('서버가 event: danger로 보내면 신뢰도가 낮아도 "위험 감지"', (tester) async {
    await pumpCard(
      tester,
      fromServer({
        'event': 'danger',
        'label': '사이렌',
        'confidence': 0.15,
        'ms': 1500,
      }),
    );

    expect(find.text('위험 감지'), findsOneWidget);
    expect(find.text('사이렌'), findsOneWidget);
  });

  testWidgets('신뢰도 값 없이 danger: true가 오면 "위험 감지"로 보여 준다', (tester) async {
    await pumpCard(tester, yam('사이렌', confidence: null, danger: true));

    expect(find.text('위험 감지'), findsOneWidget);
    expect(find.text('사이렌'), findsOneWidget);
  });

  group('방향 표시 (서버는 항상 도 단위로 보낸다)', () {
    Future<void> pumpDirection(WidgetTester tester, num? direction) {
      return pumpCard(
        tester,
        fromServer(
          {'label': '사이렌', 'confidence': 0.8, 'direction': direction},
        ),
      );
    }

    testWidgets('6 이하의 작은 각도도 도로 읽는다 (3도를 172도로 보이지 않는다)', (tester) async {
      await pumpDirection(tester, 3);

      expect(find.text('3°'), findsOneWidget);
      expect(find.text('172°'), findsNothing);
    });

    testWidgets('숫자는 그대로 도로 보여 준다', (tester) async {
      for (final (direction, shown) in [
        (0, '0°'),
        (6, '6°'),
        (90, '90°'),
        (359, '359°'),
      ]) {
        await pumpDirection(tester, direction);

        expect(find.text(shown), findsOneWidget, reason: '$direction');
      }
    });

    testWidgets('360도 이상은 한 바퀴를 뺀 각도로 보여 준다', (tester) async {
      await pumpDirection(tester, 370);

      expect(find.text('10°'), findsOneWidget);
    });

    testWidgets('나침반 화살표도 같은 각도를 가리킨다', (tester) async {
      await pumpDirection(tester, 3);

      // 스크롤 영역도 Transform을 쓰므로 화살표 아이콘을 돌리는 것만 찾는다.
      final transform = tester.widget<Transform>(
        find.byWidgetPredicate((w) => w is Transform && w.child is Icon),
      );
      final m = transform.transform.storage;
      final rotationDeg = math.atan2(m[1], m[0]) * 180 / math.pi;
      // 화살표는 -(방향 + 90)도만큼 돌린다.
      expect(rotationDeg, closeTo(-93, 0.001));
    });

    testWidgets('음수는 "방향 모름"으로 보여 준다', (tester) async {
      await pumpDirection(tester, -1);

      expect(find.text('방향'), findsOneWidget);
      expect(find.text('모름'), findsOneWidget);
      expect(find.textContaining('°'), findsNothing);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
    });

    testWidgets('방향 값이 없으면 방향 칸을 보여 주지 않는다', (tester) async {
      await pumpDirection(tester, null);

      expect(find.text('방향'), findsNothing);
    });
  });

  testWidgets('JSON 문자열 라벨은 정리한 라벨로 보여 준다', (tester) async {
    await pumpCard(tester, yam('{"label": "Siren", "conf": 0.9}'));

    expect(find.text('Siren'), findsOneWidget);
  });
}
