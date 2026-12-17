// lib/widgets/yamnet_card.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/danger_rule.dart';
import '../models/events.dart';
import '../theme/tokens.dart';
import 'no_signal_card.dart';

/// YAMNet 이벤트 표시 카드.
///
/// 소리 상태는 [DangerRule.classify]로만 판단한다. 서버가 소리를 분석하지
/// 못한 이벤트(no-audio)는 안전 대신 [NoSignalCard]로 보여 준다.
/// 위험 카드를 7초간 유지하는 일은 이 카드를 띄우는 EventViewerPage가 맡는다.
class YamnetCard extends StatelessWidget {
  const YamnetCard({super.key, this.event});
  final YamnetEvent? event;

  static String _labelKo(String label) {
    final s = label.trim().toLowerCase();
    if (s == 'safe') return '안전';
    if (s == 'horn' || s == 'car horn') return '경적소리';
    return label.isEmpty ? '대기 중' : label;
  }

  @override
  Widget build(BuildContext context) {
    final e = event;
    if (e == null) return const SizedBox.shrink();

    final status = DangerRule.classify(e);
    if (status == SoundStatus.noSignal) return const NoSignalCard();

    final label = DangerRule.normalizeLabel(e.label);

    // 서버는 방향을 항상 도(degree) 단위로 보낸다.
    // 값이 없으면 방향 칸을 숨기고, 음수면 "방향 모름"으로 보여 준다.
    final dir = e.direction?.toDouble();
    final showDirection = dir != null && dir.isFinite;
    final dirDeg = (dir != null && dir.isFinite && dir >= 0) ? dir % 360 : null;

    final isDanger = status == SoundStatus.danger;
    final titleText = isDanger ? _labelKo(label) : '안전';

    final accent = isDanger ? AppColors.danger : AppColors.success;
    final accentSoft = isDanger ? AppColors.dangerSoft : AppColors.successSoft;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _StatusPill(
              text: isDanger ? '위험 감지' : '안전 상태',
              color: accent,
              soft: accentSoft,
            ),
            const SizedBox(height: 18),
            _PulseIcon(
              color: accent,
              soft: accentSoft,
              isDanger: isDanger,
            ),
            const SizedBox(height: 16),
            Text(
              titleText,
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: accent,
              ),
              textAlign: TextAlign.center,
            ),
            if (showDirection) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.md + 2),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Compass(angleDeg: dirDeg, color: accent),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '방향',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dirDeg == null ? '모름' : '${dirDeg.round() % 360}°',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.text,
    required this.color,
    required this.soft,
  });
  final String text;
  final Color color;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseIcon extends StatefulWidget {
  const _PulseIcon({
    required this.color,
    required this.soft,
    required this.isDanger,
  });
  final Color color;
  final Color soft;
  final bool isDanger;

  @override
  State<_PulseIcon> createState() => _PulseIconState();
}

class _PulseIconState extends State<_PulseIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.isDanger) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant _PulseIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isDanger && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.isDanger && _ctrl.isAnimating) {
      _ctrl.stop();
      _ctrl.reset();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      height: 132,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.isDanger)
            AnimatedBuilder(
              animation: _ctrl,
              builder: (_, __) {
                final t = _ctrl.value;
                final size = 96 + t * 36;
                return Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color.withValues(alpha: (1 - t) * 0.22),
                  ),
                );
              },
            ),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.soft,
            ),
            child: Icon(
              widget.isDanger
                  ? Icons.warning_amber_rounded
                  : Icons.shield_outlined,
              color: widget.color,
              size: 52,
            ),
          ),
        ],
      ),
    );
  }
}

class _Compass extends StatelessWidget {
  const _Compass({required this.angleDeg, required this.color});

  /// null이면 방향을 모르는 것이라 화살표 대신 물음표를 보여 준다.
  final double? angleDeg;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final angle = angleDeg;
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      alignment: Alignment.center,
      child: angle == null
          ? const Icon(
              Icons.question_mark_rounded,
              color: AppColors.textMuted,
              size: 30,
            )
          : Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..rotateZ(-(angle + 90) * math.pi / 180.0),
              child: Icon(Icons.arrow_forward_rounded, color: color, size: 34),
            ),
    );
  }
}
