// test/utils/yolo_utils_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:freeze_app/models/events.dart';
import 'package:freeze_app/utils/yolo_utils.dart';

/// 서버 JSON을 앱과 같은 경로(EventBase.fromJson)로 읽는다.
YoloEvent yoloFromServer(Map<String, dynamic> json) =>
    EventBase.fromJson(json) as YoloEvent;

// 실제 서버(routes/routes_ws/camera_ws.py)가 만드는 사진·영상 주소
const snapUrl = 'http://127.0.0.1:8000/clips/snap_20261213_053518.jpg';
const clipUrl = 'http://127.0.0.1:8000/clips/clip_20261213_053518.mp4';
const noRaw = {'idx': -1, 'label': '', 'conf': 0.0};

void main() {
  group('사진 목록에 보여 줄 이벤트 (showInPhotoList)', () {
    // _publish_snapshot: group_label을 빈 문자열로 보낸다
    test('서버 스냅샷은 group_label이 빈 문자열이어도 보여 준다', () {
      final e = yoloFromServer({
        'type': 'snapshot',
        'source': 'yolo',
        'ts': 1797482118123,
        'file': snapUrl,
        'time': 1797482118,
        'direction': -1,
        'group_label': '',
        'group_conf': 0.0,
        'dbfs': -120.0,
        'raw': noRaw,
        'transcript': '',
        'files': {'snapshot_url': snapUrl},
      });

      expect(e.label, isEmpty);
      expect(e.file, snapUrl);
      expect(showInPhotoList(e), isTrue);
    });

    // 같은 스냅샷을 broadcast_info로 한 번 더 보낸다 (event: snapshot, label: "")
    test('event: snapshot으로 오는 스냅샷도 라벨이 비어 있어도 보여 준다', () {
      final e = yoloFromServer({
        'type': 'event',
        'topic': 'public',
        'ts': 1797482118130,
        'event': 'snapshot',
        'source': 'yolo',
        'direction': -1,
        'label': '',
        'confidence': 0.0,
        'dbfs': -120.0,
        'ms': 0,
        'angle': -1,
        'strength': 100,
        'raw': noRaw,
        'files': {'snapshot_url': snapUrl},
      });

      expect(e.label, isEmpty);
      expect(showInPhotoList(e), isTrue);
    });

    test('녹화 시작(recording_started, mp4)은 지금처럼 숨긴다', () {
      final direct = yoloFromServer({
        'type': 'recording_started',
        'source': 'yolo',
        'ts': 1797482118140,
        'file': clipUrl,
        'time': 1797482118,
        'files': {'video_url': clipUrl},
        'direction': -1,
        'group_label': '',
        'group_conf': 0.0,
        'dbfs': -120.0,
        'raw': noRaw,
        'transcript': '',
      });
      final viaBroadcastInfo = yoloFromServer({
        'type': 'event',
        'topic': 'public',
        'ts': 1797482118150,
        'event': 'recording_started',
        'source': 'yolo',
        'direction': -1,
        'label': '',
        'confidence': 0.0,
        'dbfs': -120.0,
        'ms': 0,
        'angle': -1,
        'strength': 100,
        'raw': noRaw,
        'transcript': '',
        'files': {'video_url': clipUrl},
      });

      expect(showInPhotoList(direct), isFalse);
      expect(showInPhotoList(viaBroadcastInfo), isFalse);
    });

    test('녹화 시작은 서버가 라벨을 채워 보내도 숨긴다', () {
      final e = yoloFromServer({
        'type': 'recording_started',
        'source': 'yolo',
        'file': clipUrl,
        'time': 1797482118,
        'group_label': '사이렌',
      });

      expect(showInPhotoList(e), isFalse);
    });

    test('라벨이 있는 YOLO 이벤트는 지금처럼 보여 준다', () {
      final e = yoloFromServer({
        'source': 'yolo',
        'label': 'person',
        'file': 'http://127.0.0.1:8000/clips/person.jpg',
        'time': 1797482118,
      });

      expect(showInPhotoList(e), isTrue);
    });

    test('스냅샷이 아니면서 라벨이 비었거나 "null"이면 지금처럼 숨긴다', () {
      for (final label in ['', '  ', 'null', 'NULL']) {
        final e = yoloFromServer({
          'source': 'yolo',
          'label': label,
          'file': 'http://127.0.0.1:8000/clips/x.jpg',
          'time': 1797482118,
        });

        expect(showInPhotoList(e), isFalse, reason: '"$label"');
      }
    });
  });
}
