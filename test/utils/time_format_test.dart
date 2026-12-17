// test/utils/time_format_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:freeze_app/utils/time_format.dart';

void main() {
  group('koreanClock: "오후 2:31"처럼 오전·오후와 12시간제로 보여 준다', () {
    final cases = {
      DateTime(2026, 12, 17, 14, 31): '오후 2:31',
      DateTime(2026, 12, 17, 9, 7): '오전 9:07',
      DateTime(2026, 12, 17, 0, 5): '오전 12:05',
      DateTime(2026, 12, 17, 12, 0): '오후 12:00',
      DateTime(2026, 12, 17, 23, 59): '오후 11:59',
    };

    cases.forEach((time, shown) {
      test('${time.hour}시 ${time.minute}분 → $shown', () {
        expect(koreanClock(time), shown);
      });
    });
  });
}
