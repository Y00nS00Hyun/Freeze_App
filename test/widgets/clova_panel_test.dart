// test/widgets/clova_panel_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freeze_app/models/events.dart';
import 'package:freeze_app/theme/tokens.dart';
import 'package:freeze_app/widgets/clova_panel.dart';

const caption = '불이야! 모두 대피하세요';
final receivedAt = DateTime(2026, 12, 17, 14, 31);

/// 서버가 키워드를 들었을 때 보내는 whisper_hit 이벤트
ClovaEvent whisperHit(String text) =>
    EventBase.fromJson({
          'type': 'event',
          'event': 'whisper_hit',
          'source': 'whisper',
          'label': 'safe',
          'transcript': text,
        })
        as ClovaEvent;

Future<void> pumpPanel(
  WidgetTester tester, {
  ClovaEvent? event,
  DateTime? at,
  bool connected = true,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ClovaPanel(event: event, receivedAt: at, connected: connected),
      ),
    ),
  );
}

Color? colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  testWidgets('"CLOVA" 대신 앱이 자막을 받은 시각을 보여 준다', (tester) async {
    await pumpPanel(tester, event: whisperHit(caption), at: receivedAt);

    expect(find.text('인식 결과'), findsOneWidget);
    expect(find.text(caption), findsOneWidget);
    expect(find.text('오후 2:31'), findsOneWidget);
    expect(find.text('CLOVA'), findsNothing);
  });

  testWidgets('연결된 동안에는 자막을 진하게 보여 준다', (tester) async {
    await pumpPanel(tester, event: whisperHit(caption), at: receivedAt);

    expect(colorOf(tester, caption), AppColors.ink);
  });

  testWidgets('연결이 끊겨도 자막과 시각은 지우지 않고 글자만 흐리게 한다', (tester) async {
    await pumpPanel(
      tester,
      event: whisperHit(caption),
      at: receivedAt,
      connected: false,
    );

    expect(find.text(caption), findsOneWidget);
    expect(find.text('오후 2:31'), findsOneWidget);
    final color = colorOf(tester, caption)!;
    expect(color, ClovaPanel.dimmedTextColor);
    expect(color.a, lessThan(AppColors.ink.a));
  });

  testWidgets('자막이 아직 없으면 안내 문구만 보여 주고 시각은 없다', (tester) async {
    await pumpPanel(tester);

    expect(find.text('인식 중'), findsOneWidget);
    expect(find.text('주변 음성을 분석하는 중입니다'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^(오전|오후) ')), findsNothing);
    expect(find.text('CLOVA'), findsNothing);
  });
}
