// lib/models/danger_rule.dart
import 'dart:convert';

import 'events.dart';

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

  /// 라벨에 들어 있으면 위험이 아닌 것으로 보는 키워드
  /// (음성류, 무음, 안전, 서버의 소리 없음 라벨 no-audio)
  static const Set<String> nonDangerKeywords = {
    'speech', 'talking', 'conversation', 'narration', 'monologue',
    'debate', 'dialogue', 'chant', 'narrator', 'singing', 'silence', 'safe',
    '안전', 'no-audio',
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

  /// [e]가 위험한 소리인지 판단한다.
  ///
  /// 1. 서버가 event: "danger"를 보냈으면 신뢰도와 상관없이 위험이다.
  ///    서버는 사이렌 신뢰도가 0.10만 넘어도 진동을 보내므로, 앱 기준으로 다시
  ///    거르면 벨트는 울리는데 화면은 "안전"으로 보일 수 있다.
  /// 2. 신뢰도 값이 있는데 [minConfidence]보다 낮으면 위험이 아니다.
  /// 3. 서버가 `danger` 값을 보냈으면 그 값을 따른다.
  ///    신뢰도 값이 없어도 서버가 위험이라고 하면 위험이다.
  /// 4. 서버 판단이 없으면 신뢰도 값이 있을 때만 라벨로 판단한다.
  ///    라벨에 [nonDangerKeywords]가 없으면 위험으로 본다.
  static bool isDanger(YamnetEvent e) {
    if (isServerDangerEvent(e)) return true;

    final conf = e.confidence;
    if (conf != null && conf < minConfidence) return false;

    final serverDanger = e.danger;
    if (serverDanger != null) return serverDanger;

    if (conf == null) return false;
    return !isNonDangerLabel(e.label);
  }
}
