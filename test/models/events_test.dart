// test/models/events_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:freeze_app/models/events.dart';

YamnetEvent parseYamnet(Map<String, dynamic> j) =>
    EventBase.fromJson({'source': 'yamnet', ...j}) as YamnetEvent;

YoloEvent parseYolo(Map<String, dynamic> j) =>
    EventBase.fromJson({'source': 'yolo', ...j}) as YoloEvent;

ClovaEvent parseClova(Map<String, dynamic> j) =>
    EventBase.fromJson({'source': 'clova', ...j}) as ClovaEvent;

void main() {
  group('EventBase.fromJson 분기', () {
    test('서버의 위험음 메시지(label·confidence·ms)는 YamnetEvent로 읽는다', () {
      final e = EventBase.fromJson(
        {'label': '사이렌', 'confidence': 0.82, 'ms': 1500},
      );

      expect(e, isA<YamnetEvent>());
      final y = e as YamnetEvent;
      expect(y.label, '사이렌');
      expect(y.confidence, 0.82);
      expect(y.ms, 1500);
      expect(y.danger, isNull);
      expect(y.event, 'yamnet');
      expect(y.source, 'yamnet');
    });

    test('서버가 보내는 라벨(사이렌, 경보/알람, safe, no-audio)을 그대로 읽는다', () {
      for (final label in ['사이렌', '경보/알람', 'safe', 'no-audio']) {
        final e = EventBase.fromJson({'label': label, 'confidence': 0.9});

        expect(e, isA<YamnetEvent>(), reason: label);
        expect((e as YamnetEvent).label, label);
      }
    });

    test('source나 type이 yamnet이면 분류 키가 없어도 YamnetEvent', () {
      expect(
        EventBase.fromJson({'source': 'yamnet', 'label': 'no-audio'}),
        isA<YamnetEvent>(),
      );
      expect(EventBase.fromJson({'type': 'yamnet'}), isA<YamnetEvent>());
    });

    test('분류 키(cat, raw, danger, group)가 있으면 YamnetEvent', () {
      final messages = <Map<String, dynamic>>[
        {'cat': '사이렌 (0.8)'},
        {'raw': '사이렌 (0.8)'},
        {'danger': true},
        {'group': 'alarm'},
      ];
      for (final j in messages) {
        expect(EventBase.fromJson(j), isA<YamnetEvent>(), reason: '$j');
      }
    });

    test('event: danger면 신뢰도 키가 없어도 YamnetEvent로 읽는다', () {
      final e = EventBase.fromJson(
        {'event': 'danger', 'label': '사이렌', 'ms': 1500},
      );

      expect(e, isA<YamnetEvent>());
      expect(e.event, 'danger');
    });

    test('label만 있고 신뢰도 키가 없으면 YAMNet으로 보지 않는다', () {
      expect(EventBase.fromJson({'label': '사이렌'}), isA<UnknownEvent>());
    });

    test('YOLO: source·type이 yolo, snapshot, yolo_recording_done이면 YoloEvent', () {
      expect(
        EventBase.fromJson({'source': 'yolo', 'label': 'car'}),
        isA<YoloEvent>(),
      );
      expect(EventBase.fromJson({'type': 'snapshot'}), isA<YoloEvent>());
      expect(
        EventBase.fromJson({'event': 'yolo_recording_done'}),
        isA<YoloEvent>(),
      );
    });

    test('STT: clova·whisper·stt·transcript이거나 transcript 키가 있으면 ClovaEvent',
        () {
      final messages = <Map<String, dynamic>>[
        {'source': 'clova', 'text': '안녕하세요'},
        {'source': 'whisper', 'text': '안녕하세요'},
        {'type': 'stt', 'text': '안녕하세요'},
        {'event': 'transcript', 'text': '안녕하세요'},
        {'transcript': '안녕하세요'},
      ];
      for (final j in messages) {
        expect(EventBase.fromJson(j), isA<ClovaEvent>(), reason: '$j');
      }
    });

    test('YOLO, STT, YAMNet 순으로 먼저 맞는 쪽을 고른다', () {
      expect(
        EventBase.fromJson({'source': 'yolo', 'label': 'car', 'confidence': 0.9}),
        isA<YoloEvent>(),
      );
      expect(
        EventBase.fromJson(
          {'source': 'clova', 'label': '사이렌', 'confidence': 0.9},
        ),
        isA<ClovaEvent>(),
      );
    });

    test('source·type은 대소문자를 가리지 않는다', () {
      expect(EventBase.fromJson({'source': 'YAMNET'}), isA<YamnetEvent>());
      expect(EventBase.fromJson({'type': 'Snapshot'}), isA<YoloEvent>());
    });

    test('type이 있으면 event 대신 type으로 분기한다', () {
      expect(
        EventBase.fromJson({'type': 'yamnet', 'event': 'transcript'}),
        isA<YamnetEvent>(),
      );
    });

    test('어디에도 맞지 않으면 UnknownEvent', () {
      final e = EventBase.fromJson({'type': 'ping'});

      expect(e, isA<UnknownEvent>());
      expect(e.event, 'ping');
      expect(e.source, 'unknown');
    });
  });

  group('YamnetEvent 파싱', () {
    test('신뢰도: 0~1 숫자, 숫자 문자열, 퍼센트 문자열, 100 기준 숫자를 0~1로 읽는다', () {
      expect(parseYamnet({'confidence': 0.82}).confidence, 0.82);
      expect(parseYamnet({'confidence': '0.82'}).confidence, 0.82);
      expect(parseYamnet({'confidence': '82%'}).confidence, closeTo(0.82, 1e-9));
      expect(parseYamnet({'confidence': 82}).confidence, closeTo(0.82, 1e-9));
    });

    test('confidence가 없으면 conf, score 순으로 읽는다', () {
      expect(parseYamnet({'conf': 0.5}).confidence, 0.5);
      expect(parseYamnet({'score': 0.4}).confidence, 0.4);
      expect(parseYamnet({'confidence': 0.9, 'conf': 0.5}).confidence, 0.9);
    });

    test('신뢰도 키가 없으면 raw·cat의 괄호 안 점수를 쓰고, 라벨은 괄호 앞부분이다', () {
      final e = parseYamnet({'raw': '경보/알람 (0.67)'});

      expect(e.label, '경보/알람');
      expect(e.confidence, 0.67);
    });

    test('신뢰도는 0~1 범위로 자른다', () {
      expect(parseYamnet({'confidence': 150}).confidence, 1.0);
      expect(parseYamnet({'confidence': -0.2}).confidence, 0.0);
    });

    test('신뢰도 값이 없으면 0이 아니라 null이다', () {
      expect(parseYamnet({'label': '사이렌'}).confidence, isNull);
      expect(
        parseYamnet({'label': '사이렌', 'confidence': null}).confidence,
        isNull,
      );
      expect(parseYamnet({'label': '사이렌', 'confidence': 0}).confidence, 0.0);
    });

    test('라벨은 label, 없으면 name을 쓰고 앞뒤 공백을 지운다', () {
      expect(
        parseYamnet({'label': '  사이렌  ', 'confidence': 0.8}).label,
        '사이렌',
      );
      expect(parseYamnet({'name': 'safe', 'confidence': 0.8}).label, 'safe');
    });

    test('danger는 bool일 때만 읽는다', () {
      expect(parseYamnet({'danger': true}).danger, isTrue);
      expect(parseYamnet({'danger': false}).danger, isFalse);
      expect(parseYamnet({'danger': 'true'}).danger, isNull);
      expect(parseYamnet({'label': '사이렌', 'confidence': 0.8}).danger, isNull);
    });

    test('ms(진동 시간)는 숫자와 숫자 문자열을 읽는다', () {
      expect(parseYamnet({'ms': 1500}).ms, 1500);
      expect(parseYamnet({'ms': '1500'}).ms, 1500);
      expect(parseYamnet({'ms': 0}).ms, 0);
      expect(parseYamnet({}).ms, isNull);
    });

    test('방향은 direction, 없으면 dir을 읽는다', () {
      expect(parseYamnet({'direction': 90}).direction, 90);
      expect(parseYamnet({'dir': '45.5'}).direction, 45.5);
    });
  });

  group('YoloEvent 파싱', () {
    test('라벨·신뢰도는 group_label·group_conf를 먼저 쓴다', () {
      final e = parseYolo({
        'label': 'car',
        'confidence': 0.5,
        'group_label': 'vehicle',
        'group_conf': 0.9,
      });

      expect(e.label, 'vehicle');
      expect(e.confidence, 0.9);
    });

    test('파일 주소는 file, files의 snapshot_url·video_url·file·url, data 순으로 찾는다',
        () {
      expect(parseYolo({'file': ' /a.jpg '}).file, '/a.jpg');
      expect(
        parseYolo({
          'files': {'video_url': '/v.mp4', 'url': '/u'},
        }).file,
        '/v.mp4',
      );
      expect(
        parseYolo({
          'files': {'url': '/u'},
        }).file,
        '/u',
      );
      expect(
        parseYolo({'data': 'data:image/jpeg;base64,AAAA'}).file,
        'data:image/jpeg;base64,AAAA',
      );
    });

    test('라벨 없는 snapshot은 라벨을 "snapshot"으로 두고 data를 썸네일로 쓴다', () {
      final e = EventBase.fromJson(
        {'type': 'snapshot', 'data': 'data:image/jpeg;base64,AAAA'},
      ) as YoloEvent;

      expect(e.label, 'snapshot');
      expect(e.thumbnail, 'data:image/jpeg;base64,AAAA');
    });

    test('시각은 time, ts, timestamp 순으로 읽는다', () {
      expect(parseYolo({'time': 1700000000, 'ts': 1}).time, 1700000000);
      expect(parseYolo({'ts': 1700000000}).time, 1700000000);
      expect(parseYolo({'timestamp': '1700000001'}).time, 1700000001);
      expect(parseYolo({}).time, isNull);
    });

    test('bbox의 숫자 문자열은 숫자로, 읽을 수 없는 값은 0으로 바꾼다', () {
      expect(
        parseYolo({
          'bbox': [1, '2.5', null],
        }).bbox,
        [1, 2.5, 0],
      );
    });
  });

  group('ClovaEvent 파싱', () {
    test('문장은 transcript, text, sentence 순으로 읽는다', () {
      expect(parseClova({'transcript': '가', 'text': '나'}).text, '가');
      expect(parseClova({'text': '나', 'sentence': '다'}).text, '나');
      expect(parseClova({'sentence': '다'}).text, '다');
      expect(parseClova({}).text, '');
    });

    test('event·source가 없으면 transcript·clova로 둔다', () {
      final e = EventBase.fromJson({'transcript': '불이야'}) as ClovaEvent;

      expect(e.event, 'transcript');
      expect(e.source, 'clova');
    });

    test('sr·dur·dbfs는 숫자 문자열도 읽는다', () {
      final e = parseClova({'sr': '16000', 'dur': '1.5', 'dbfs': -20});

      expect(e.sr, 16000);
      expect(e.dur, 1.5);
      expect(e.dbfs, -20.0);
    });
  });
}
