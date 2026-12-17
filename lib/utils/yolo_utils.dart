// lib/utils/yolo_utils.dart
import '../models/events.dart';

/// 사진 목록(YoloPage)에 보여 줄 YOLO 이벤트인지
///
/// - 스냅샷(type 또는 event가 snapshot)은 라벨이 비어 있어도 보여 준다.
///   서버는 스냅샷의 group_label을 빈 문자열로 보낸다.
/// - 녹화 시작(recording_started)은 사진이 아니라 mp4 영상이라 숨긴다.
/// - 녹화 종료도 mp4 영상이라 숨긴다. 서버는 이 알림을 event가 아니라
///   label에 yolo_recording_done으로 넣어 보낸다.
/// - 그 밖의 이벤트는 라벨이 있을 때만 보여 준다.
bool showInPhotoList(YoloEvent e) {
  final kind = e.event.trim().toLowerCase();
  final label = e.label.trim();
  if (kind == 'recording_started') return false;
  if (label.toLowerCase() == 'yolo_recording_done') return false;
  if (kind == 'snapshot') return true;

  return label.isNotEmpty && label.toLowerCase() != 'null';
}

/// 두 자리로 zero-pad
String pad2(int v) => v.toString().padLeft(2, '0');

String? fileNameFromEpoch(int? epochSec) {
  if (epochSec == null) return null;
  final dt = DateTime.fromMillisecondsSinceEpoch(
    epochSec * 1000,
    isUtc: true,
  ).toLocal();
  return '${dt.year}_${pad2(dt.month)}_${pad2(dt.day)}_'
      '${pad2(dt.hour)}${pad2(dt.minute)}${pad2(dt.second)}.jpg';
}

String dateKeyFromEpoch(int? epochSec) {
  if (epochSec == null) return 'unknown';
  final dt = DateTime.fromMillisecondsSinceEpoch(
    epochSec * 1000,
    isUtc: true,
  ).toLocal();
  return '${dt.year}-${pad2(dt.month)}-${pad2(dt.day)}';
}
