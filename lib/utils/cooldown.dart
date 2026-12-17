// lib/utils/cooldown.dart

/// 같은 키는 [window] 안에 한 번만 통과시킨다.
///
/// 키마다 마지막으로 통과한 시각을 따로 기억한다. 그래서 다른 키가 사이에
/// 끼어도(A → B → A) 먼저 통과한 키의 쿨다운은 그대로 남는다.
class Cooldown {
  Cooldown(this.window);

  final Duration window;
  final Map<String, DateTime> _passedAt = {};

  /// [key]를 지금 통과시켜도 되면 true를 돌려주고 통과 시각을 기록한다.
  /// 막힌 호출은 false를 돌려주고 쿨다운을 늘리지 않는다.
  /// [now]를 주지 않으면 현재 시각을 쓴다.
  bool allow(String key, {DateTime? now}) {
    final t = now ?? DateTime.now();
    // 쿨다운이 끝난 기록과, 기기 시계가 뒤로 가서 미래 시각이 된 기록을 지운다.
    // 미래 시각 기록을 남겨 두면 시계가 그 시각을 따라잡을 때까지 알림이 막힌다.
    _passedAt.removeWhere((_, at) {
      final elapsed = t.difference(at);
      return elapsed.isNegative || elapsed >= window;
    });
    if (_passedAt.containsKey(key)) return false;
    _passedAt[key] = t;
    return true;
  }
}
