// lib/utils/signal_watch.dart
import 'dart:async';

/// 소리 이벤트가 [timeout] 동안 오지 않으면 신호가 끊긴 것으로 본다.
///
/// 이벤트를 받을 때마다 [restart]를 부르면 마지막 이벤트부터 다시 잰다.
class SignalWatch {
  SignalWatch(this.timeout, {required this.onLost});

  final Duration timeout;

  /// 끊김으로 바뀔 때 한 번 부른다.
  final void Function() onLost;

  Timer? _timer;
  bool _lost = false;

  /// 마지막 [restart] 뒤로 [timeout]이 지났는지
  bool get lost => _lost;

  /// 소리 이벤트를 받았거나 서버에 막 연결됐을 때 부른다.
  void restart() {
    _lost = false;
    _timer?.cancel();
    _timer = Timer(timeout, () {
      _lost = true;
      onLost();
    });
  }

  /// 서버 연결이 끊겼을 때처럼 잴 필요가 없을 때 부른다. 끊김 표시도 지운다.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _lost = false;
  }
}
