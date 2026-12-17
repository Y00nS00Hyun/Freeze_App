// test/config_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:freeze_app/config.dart';

void main() {
  // flutter test를 --dart-define 없이 돌리면 기본값이 들어간다.
  test('WS_ENDPOINT를 넘기지 않으면 같은 컴퓨터의 서버(localhost:8000)에 연결한다', () {
    expect(wsEndpoint, 'ws://localhost:8000/ws/app?topic=public');
  });
}
