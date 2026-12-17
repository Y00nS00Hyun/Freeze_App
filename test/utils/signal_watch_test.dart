// test/utils/signal_watch_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:freeze_app/utils/signal_watch.dart';

// testWidgets 안의 Timer는 가짜 시계로 돌아서 tester.pump로 시간을 넘긴다.
// 테스트가 끝날 때 Timer가 남아 있으면 실패하므로, 남는 경우엔 stop()을 부른다.
void main() {
  const timeout = Duration(seconds: 5);

  testWidgets('재기 시작하기 전에는 끊김으로 보지 않는다', (tester) async {
    var lostCalls = 0;
    final watch = SignalWatch(timeout, onLost: () => lostCalls++);

    await tester.pump(const Duration(seconds: 10));

    expect(watch.lost, isFalse);
    expect(lostCalls, 0);
  });

  testWidgets('마지막 이벤트 뒤 5초가 되면 끊김으로 보고 한 번만 알린다', (tester) async {
    var lostCalls = 0;
    final watch = SignalWatch(timeout, onLost: () => lostCalls++);

    watch.restart();
    await tester.pump(const Duration(milliseconds: 4999));
    expect(watch.lost, isFalse);
    expect(lostCalls, 0);

    await tester.pump(const Duration(milliseconds: 1));
    expect(watch.lost, isTrue);
    expect(lostCalls, 1);

    await tester.pump(const Duration(seconds: 10));
    expect(lostCalls, 1);
  });

  testWidgets('이벤트가 1초에 5번씩 계속 오면 끊김으로 보지 않는다', (tester) async {
    var lostCalls = 0;
    final watch = SignalWatch(timeout, onLost: () => lostCalls++);

    watch.restart();
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      watch.restart();
    }

    expect(watch.lost, isFalse);
    expect(lostCalls, 0);
    watch.stop();
  });

  testWidgets('이벤트가 오면 5초를 처음부터 다시 잰다', (tester) async {
    final watch = SignalWatch(timeout, onLost: () {});

    watch.restart();
    await tester.pump(const Duration(seconds: 4));
    watch.restart();
    await tester.pump(const Duration(seconds: 4));
    expect(watch.lost, isFalse);

    await tester.pump(const Duration(seconds: 1));
    expect(watch.lost, isTrue);
  });

  testWidgets('끊긴 뒤 이벤트가 다시 오면 끊김이 풀린다', (tester) async {
    var lostCalls = 0;
    final watch = SignalWatch(timeout, onLost: () => lostCalls++);

    watch.restart();
    await tester.pump(timeout);
    expect(watch.lost, isTrue);

    watch.restart();
    expect(watch.lost, isFalse);

    await tester.pump(timeout);
    expect(watch.lost, isTrue);
    expect(lostCalls, 2);
  });

  testWidgets('stop()하면 더 재지 않고 끊김도 풀린다 (서버 연결이 끊긴 경우)', (tester) async {
    var lostCalls = 0;
    final watch = SignalWatch(timeout, onLost: () => lostCalls++);

    watch.restart();
    await tester.pump(timeout);
    expect(watch.lost, isTrue);

    watch.stop();
    expect(watch.lost, isFalse);

    watch.restart();
    await tester.pump(const Duration(seconds: 3));
    watch.stop();
    await tester.pump(const Duration(seconds: 10));
    expect(watch.lost, isFalse);
    expect(lostCalls, 1);
  });
}
