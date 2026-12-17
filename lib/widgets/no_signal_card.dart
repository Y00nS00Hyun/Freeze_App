// lib/widgets/no_signal_card.dart
import 'package:flutter/material.dart';
import '../theme/tokens.dart';

/// 소리 신호를 확인할 수 없을 때 보여 주는 카드.
///
/// 서버가 소리 분석에 실패했거나(no-audio), 연결된 채로 소리 이벤트가
/// 끊겼을 때 쓴다. 조용한 것과 다르므로 "안전"으로 보이지 않게 한다.
class NoSignalCard extends StatelessWidget {
  const NoSignalCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceMuted,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.mic_off_rounded,
              size: 44,
              color: AppColors.iconMuted,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            '소리 신호를 확인할 수 없어요',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            '지금은 위험한 소리를 알려드리지 못할 수 있어요',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
