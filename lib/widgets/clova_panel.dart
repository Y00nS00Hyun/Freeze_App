// lib/widgets/clova_panel.dart
import 'package:flutter/material.dart';
import '../models/events.dart';
import '../theme/tokens.dart';
import '../utils/time_format.dart';

/// 음성 자막 패널.
///
/// 마지막 자막은 연결이 끊겨도 지우지 않는다. 대신 앱이 받은 시각을 함께
/// 보여 주고, 연결이 끊긴 동안에는 지난 자막인 것을 알 수 있게 글자를 흐리게 한다.
class ClovaPanel extends StatelessWidget {
  const ClovaPanel({
    super.key,
    this.event,
    this.receivedAt,
    this.connected = true,
  });

  final ClovaEvent? event;

  /// 앱이 이 자막을 받은 시각
  final DateTime? receivedAt;

  /// 서버와 연결되어 있는지
  final bool connected;

  /// 연결이 끊긴 동안 지난 자막에 쓰는 흐린 글자색
  static final Color dimmedTextColor = AppColors.ink.withValues(alpha: 0.35);

  @override
  Widget build(BuildContext context) {
    final hasText = event != null && event!.text.trim().isNotEmpty;
    final header = hasText ? '인식 결과' : '인식 중';
    final text = hasText ? event!.text : '주변 음성을 분석하는 중입니다';
    final at = receivedAt;
    final time = (hasText && at != null) ? koreanClock(at) : null;

    final Color textColor;
    if (!hasText) {
      textColor = AppColors.textMuted;
    } else if (connected) {
      textColor = AppColors.ink;
    } else {
      textColor = dimmedTextColor;
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.mic_none_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      header,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (time != null)
                Text(
                  time,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Text(
                text,
                style: TextStyle(
                  color: textColor,
                  fontSize: 20,
                  height: 1.55,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
