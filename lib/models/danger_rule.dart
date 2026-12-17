// lib/models/danger_rule.dart
import 'dart:convert';

import 'events.dart';

/// YAMNet 이벤트 하나가 알려 주는 소리 상태
enum SoundStatus {
  /// 위험한 소리
  danger,

  /// 위험하지 않은 소리
  safe,

  /// 서버가 소리를 분석하지 못했다. 조용하다는 뜻이 아니므로 안전이 아니다.
  noSignal,
}

/// YAMNet 이벤트의 위험 판단 기준.
///
/// 알림과 7초 유지(EventViewerPage), 화면 표시(YamnetCard)가 모두 이 기준만
/// 쓴다. 두 곳의 판단이 어긋나지 않도록 기준은 여기 한 곳에만 둔다.
class DangerRule {
  DangerRule._();

  /// 신뢰도가 이 값보다 낮으면 위험으로 보지 않는다.
  /// 서버가 event: "danger"로 보낸 이벤트에는 쓰지 않는다.
  static const double minConfidence = 0.30;

  /// 서버가 위험으로 판단해 진동을 보낸 이벤트의 event 값
  static const String serverDangerEvent = 'danger';

  /// 서버가 소리 분석에 실패했을 때 보내는 라벨
  static const String noSignalLabel = 'no-audio';

  /// 라벨에 들어 있으면 위험이 아닌 것으로 보는 키워드 (음성류, 무음, 안전)
  static const Set<String> nonDangerKeywords = {
    'speech', 'talking', 'conversation', 'narration', 'monologue',
    'debate', 'dialogue', 'chant', 'narrator', 'singing', 'silence', 'safe',
    '안전',
  };

  /// 서버가 보낸 라벨을 비교할 수 있게 정리한다.
  ///
  /// 일부 서버 응답은 라벨 자리에 '{"label": "x", "conf": y}' 같은 JSON
  /// 문자열이나 따옴표로 감싼 문자열을 보낸다.
  static String normalizeLabel(String rawLabel) {
    final s = rawLabel.trim();
    if (s.startsWith('{')) {
      try {
        final decoded = jsonDecode(s);
        if (decoded is Map) {
          return _stripQuotes((decoded['label'] ?? rawLabel).toString());
        }
      } catch (_) {
        // 무시: 일반 문자열로 처리
      }
    }
    return _stripQuotes(s);
  }

  static String _stripQuotes(String v) {
    final s = v.trim();
    if (s.length >= 2 &&
        ((s.startsWith('"') && s.endsWith('"')) ||
            (s.startsWith("'") && s.endsWith("'")))) {
      return s.substring(1, s.length - 1).trim();
    }
    return s;
  }

  /// 위험 알림 쿨다운에서 같은 소리로 볼 키. 정리한 라벨만 쓴다.
  ///
  /// ms(진동 시간)와 신뢰도는 어떤 소리인지와 상관없으므로 키에 넣지 않는다.
  static String notiKey(YamnetEvent e) =>
      normalizeLabel(e.label).toLowerCase();

  /// 라벨에 [nonDangerKeywords] 중 하나라도 들어 있으면 true
  static bool isNonDangerLabel(String label) {
    final s = normalizeLabel(label).toLowerCase();
    return nonDangerKeywords.any(s.contains);
  }

  /// 서버가 event: "danger"로 보낸 이벤트인지
  static bool isServerDangerEvent(YamnetEvent e) =>
      e.event.trim().toLowerCase() == serverDangerEvent;

  /// 서버가 소리 분석에 실패했다고 보낸 이벤트인지 (라벨 [noSignalLabel])
  static bool isNoSignal(YamnetEvent e) =>
      normalizeLabel(e.label).toLowerCase() == noSignalLabel;

  /// [e]가 알려 주는 소리 상태를 판단한다.
  ///
  /// 1. 서버가 event: "danger"를 보냈으면 신뢰도와 상관없이 위험이다.
  ///    서버는 사이렌 신뢰도가 0.10만 넘어도 진동을 보내므로, 앱 기준으로 다시
  ///    거르면 벨트는 울리는데 화면은 "안전"으로 보일 수 있다.
  /// 2. 라벨이 [noSignalLabel]이면 서버가 소리 분석에 실패한 것이다.
  ///    조용하다는 뜻이 아니므로 신뢰도와 상관없이 [SoundStatus.noSignal]이다.
  /// 3. 신뢰도 값이 있는데 [minConfidence]보다 낮으면 위험이 아니다.
  /// 4. 서버가 `danger` 값을 보냈으면 그 값을 따른다.
  ///    신뢰도 값이 없어도 서버가 위험이라고 하면 위험이다.
  /// 5. 서버 판단이 없으면 신뢰도 값이 있을 때만 라벨로 판단한다.
  ///    라벨에 [nonDangerKeywords]가 없으면 위험으로 본다.
  ///
  /// 서버는 사이렌·경보라도 소리가 작으면(-50 dBFS 미만) 진동을 보내지 않고
  /// event: "info"로 보낸다. 앱은 이 info를 3~5번 규칙으로 다시 판단하므로
  /// 신뢰도가 [minConfidence] 이상이면 위험으로 알린다. 일부러 이렇게 둔다.
  /// 벨트는 가까운 소리만 울리고, 앱은 작은 소리도 화면으로 알린다.
  static SoundStatus classify(YamnetEvent e) {
    if (isServerDangerEvent(e)) return SoundStatus.danger;
    if (isNoSignal(e)) return SoundStatus.noSignal;
    return _isDangerSound(e) ? SoundStatus.danger : SoundStatus.safe;
  }

  /// [e]가 위험한 소리인지. 기준은 [classify]를 따른다.
  static bool isDanger(YamnetEvent e) => classify(e) == SoundStatus.danger;

  /// [classify]의 3~5번 규칙
  static bool _isDangerSound(YamnetEvent e) {
    final conf = e.confidence;
    if (conf != null && conf < minConfidence) return false;

    final serverDanger = e.danger;
    if (serverDanger != null) return serverDanger;

    if (conf == null) return false;
    return !isNonDangerLabel(e.label);
  }
}
