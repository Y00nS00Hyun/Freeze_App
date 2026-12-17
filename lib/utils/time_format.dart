// lib/utils/time_format.dart

/// 시각을 "오후 2:31"처럼 오전·오후와 12시간제로 나타낸다.
String koreanClock(DateTime t) {
  final period = t.hour < 12 ? '오전' : '오후';
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  return '$period $hour:$minute';
}
