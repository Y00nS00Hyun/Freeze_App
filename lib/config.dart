// lib/config.dart

/// 앱이 접속할 서버(WebSocket) 주소.
///
/// 실행하거나 빌드할 때 `--dart-define`으로 넘긴다.
///   flutter run --dart-define="WS_ENDPOINT=ws://<서버 주소>:8000/ws/app?topic=public"
/// 넘기지 않으면 같은 컴퓨터에서 띄운 서버(localhost:8000)에 연결한다.
const String wsEndpoint = String.fromEnvironment(
  'WS_ENDPOINT',
  defaultValue: 'ws://localhost:8000/ws/app?topic=public',
);
