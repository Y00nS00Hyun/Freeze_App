// lib/pages/event_viewer_page.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/danger_rule.dart';
import '../models/events.dart';
import '../services/ws_client.dart';
import '../services/notification_service.dart';
import '../theme/tokens.dart';
import '../utils/cooldown.dart';
import '../utils/signal_watch.dart';
import '../widgets/no_signal_card.dart';
import '../widgets/yamnet_card.dart';
import '../widgets/clova_panel.dart';
import 'main_card_kind.dart';
import 'yolo_page.dart';

class EventViewerPage extends StatefulWidget {
  const EventViewerPage({super.key, required this.endpoint});
  final String endpoint;

  @override
  State<EventViewerPage> createState() => _EventViewerPageState();
}

class _EventViewerPageState extends State<EventViewerPage> {
  static const Duration _dangerHold = Duration(seconds: 7);
  static const Duration _clovaNotiCooldown = Duration(seconds: 2);
  static const int _maxYoloHistory = 100;

  // 서버는 소리가 들어오는 동안 1초에 5번쯤 YAMNet 이벤트를 보낸다.
  // 연결된 채로 5초 동안 이벤트가 없으면 라즈베리파이가 끊긴 것으로 본다.
  static const Duration _soundSignalTimeout = Duration(seconds: 5);

  late final WsClient _ws;
  late final SignalWatch _signalWatch;

  YamnetEvent? _yam;
  YamnetEvent? _holdYam;
  ClovaEvent? _clova;
  DateTime? _clovaAt; // 앱이 마지막 자막을 받은 시각
  final List<YoloEvent> _yolos = [];
  final Set<String> _yoloKeys = {};

  Timer? _yamHideTimer;
  DateTime? _dangerHoldUntil;

  String _wsState = 'connecting';

  // YAMNet 위험 알림 쿨다운: 같은 소리는 3초에 한 번만 알린다
  final Cooldown _yamNotiCooldown = Cooldown(const Duration(seconds: 3));

  // Clova 알림 쿨다운
  String? _lastClovaText;
  DateTime _lastClovaNotiAt = DateTime.fromMillisecondsSinceEpoch(0);

  bool get _isHolding =>
      _dangerHoldUntil != null && DateTime.now().isBefore(_dangerHoldUntil!);

  @override
  void initState() {
    super.initState();
    _signalWatch = SignalWatch(_soundSignalTimeout, onLost: _onSignalLost);
    _ws = WsClient(
      widget.endpoint,
      onEvent: _onEvent,
      onState: _onState,
    );
    unawaited(_ws.connect());
  }

  @override
  void dispose() {
    _yamHideTimer?.cancel();
    _signalWatch.stop();
    _ws.dispose();
    super.dispose();
  }

  void _onEvent(EventBase evt) {
    if (!mounted) return;

    if (evt is YamnetEvent) {
      _onYamnet(evt);
    } else if (evt is ClovaEvent) {
      setState(() {
        _clova = evt;
        _clovaAt = DateTime.now();
      });
      _maybeNotifyClova(evt.text);
    } else if (evt is YoloEvent) {
      _onYolo(evt);
    }
  }

  Future<void> _onState(String s) async {
    if (!mounted) return;
    setState(() {
      _wsState = s;
      if (s == 'connected') {
        // 연결된 뒤로 소리 이벤트가 끊기는지 잰다.
        _signalWatch.restart();
      } else {
        // 연결이 끊기면 마지막 판정은 지금 상황이 아니므로 지운다.
        // 유지 중인 위험 카드는 남은 시간만 보여 주고, 그 뒤엔 연결 상태 카드가 나온다.
        // 자막은 지우지 않는다. ClovaPanel이 받은 시각과 함께 흐리게 보여 준다.
        _yam = null;
        _signalWatch.stop();
      }
    });
    if (s == 'connected') {
      await Future.delayed(const Duration(milliseconds: 150));
      if (!mounted) return;
      _ws.sendJson({'action': 'subscribe', 'topic': 'public'});
      _ws.sendJson({'action': 'subscribe', 'topic': 'app'});
    }
  }

  // ── YAMNet ────────────────────────────────────────────────────────
  void _onYamnet(YamnetEvent e) {
    final normalized = DangerRule.normalizeLabel(e.label);
    final label = normalized.isEmpty ? 'Unknown' : normalized;
    final evt = e.copyWith(label: label);
    final isDanger = DangerRule.isDanger(evt);

    // 소리 이벤트가 왔으니 끊김을 이 이벤트부터 다시 잰다.
    _signalWatch.restart();

    // 위험 카드를 유지하는 동안에도 마지막 이벤트는 기억해 둔다.
    // 유지가 끝나면 그때의 상태(안전, no-audio 등)를 바로 보여 준다.
    _yam = evt;

    if (isDanger) {
      _holdYam = _yam;
      _dangerHoldUntil = DateTime.now().add(_dangerHold);

      _yamHideTimer?.cancel();
      _yamHideTimer = Timer(_dangerHold, () {
        if (!mounted) return;
        setState(() {
          _dangerHoldUntil = null;
          // 유지가 끝났을 때 남은 카드가 지난 위험이면 계속 띄우지 않는다.
          // 그동안 새 이벤트가 없었다면 5초가 지났으므로
          // "소리 신호를 확인할 수 없어요" 카드가 나온다.
          if (identical(_yam, _holdYam)) _yam = null;
          _holdYam = null;
        });
      });

      _notifyYamnetDanger(evt);
    }
    setState(() {});
  }

  void _onSignalLost() {
    if (!mounted) return;
    setState(() {});
  }

  void _notifyYamnetDanger(YamnetEvent e) {
    if (!_yamNotiCooldown.allow(DangerRule.notiKey(e))) return;

    final conf = e.confidence;
    NotiService.I.showNow(
      kind: NotiKind.danger,
      title: '⚠️ 비상 상황 감지',
      body: conf == null
          ? e.label
          : '${e.label} · 신뢰도 ${(conf * 100).toStringAsFixed(0)}%',
    );
  }

  // ── Clova ─────────────────────────────────────────────────────────
  void _maybeNotifyClova(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return;
    // 점만 있는 텍스트는 알림 제외 (예: ".", "..", "...")
    if (RegExp(r'^\.+$').hasMatch(text)) return;

    final now = DateTime.now();
    final keyChanged = _lastClovaText != text;
    final timeOk = now.difference(_lastClovaNotiAt) >= _clovaNotiCooldown;
    if (!keyChanged && !timeOk) return;

    _lastClovaText = text;
    _lastClovaNotiAt = now;
    NotiService.I.showNow(
      kind: NotiKind.speech,
      title: '🗣️ 음성 인식',
      body: text,
    );
  }

  // ── YOLO ──────────────────────────────────────────────────────────
  void _onYolo(YoloEvent e) {
    if (e.event.toLowerCase() == 'yolo_recording_done') return;

    final key = _yoloKeyOf(e);
    if (_yoloKeys.contains(key)) return;
    _yoloKeys.add(key);

    _yolos.insert(0, e);
    if (_yolos.length > _maxYoloHistory) {
      final removed = _yolos.removeLast();
      _yoloKeys.remove(_yoloKeyOf(removed));
    }
    setState(() {});
  }

  String _yoloKeyOf(YoloEvent e) {
    final f = e.file?.trim();
    if (f != null && f.isNotEmpty) return f;
    return '${e.time ?? 0}:${e.label}'.toLowerCase();
  }

  // ── Navigation ────────────────────────────────────────────────────
  String? _httpBaseFromWs(String wsEndpoint) {
    final u = Uri.tryParse(wsEndpoint);
    if (u == null) return null;
    final scheme = u.scheme == 'wss' ? 'https' : 'http';
    final port = u.hasPort ? ':${u.port}' : '';
    return '$scheme://${u.host}$port';
  }

  void _openYoloPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => YoloPage(
          items: _yolos,
          imageBaseUrl: _httpBaseFromWs(widget.endpoint),
        ),
      ),
    );
  }

  // ── Main card ─────────────────────────────────────────────────────
  Widget _buildMainCard(MainCardKind kind, {required bool connected}) {
    switch (kind) {
      case MainCardKind.heldDanger:
      case MainCardKind.sound:
        return KeyedSubtree(
          key: const ValueKey('yamnet'),
          child: YamnetCard(
            event: kind == MainCardKind.heldDanger ? _holdYam : _yam,
          ),
        );
      case MainCardKind.noSignal:
        return const KeyedSubtree(
          key: ValueKey('no-signal'),
          child: NoSignalCard(),
        );
      case MainCardKind.connecting:
      case MainCardKind.listening:
        return KeyedSubtree(
          key: const ValueKey('idle'),
          child: _IdleStatusCard(connected: connected),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isCompact = size.width < 600;
    final yamHeight = (size.height * 0.46).clamp(340.0, 500.0);
    final connected = _wsState == 'connected';
    final cardKind = pickMainCard(
      holding: _isHolding,
      connected: connected,
      signalLost: _signalWatch.lost,
      latest: _yam,
    );

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        titleSpacing: 20,
        title: const BrandMark(),
        actions: [
          ConnectionPill(connected: connected),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'YOLO 결과 보기',
            onPressed: _openYoloPage,
            icon: const Icon(Icons.photo_library_outlined),
            color: AppColors.iconMuted,
          ),
          const SizedBox(width: 8),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: isCompact ? 12 : 20),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  SizedBox(
                    height: yamHeight,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: _buildMainCard(cardKind, connected: connected),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: ClovaPanel(
                        event: _clova,
                        receivedAt: _clovaAt,
                        connected: connected,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            gradient: AppGradients.brand,
          ),
          child: const Icon(
            Icons.graphic_eq_rounded,
            size: 18,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'Sound Sense',
          style: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}

class ConnectionPill extends StatelessWidget {
  const ConnectionPill({super.key, required this.connected});
  final bool connected;

  @override
  Widget build(BuildContext context) {
    final color = connected ? AppColors.success : AppColors.warning;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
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
            const SizedBox(width: 6),
            Text(
              connected ? 'LIVE' : 'CONNECTING',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdleStatusCard extends StatelessWidget {
  const _IdleStatusCard({required this.connected});
  final bool connected;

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
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primarySoft,
            ),
            child: Icon(
              connected ? Icons.hearing_outlined : Icons.wifi_tethering_rounded,
              size: 44,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            connected ? '소리를 듣고 있어요' : '연결 중...',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            connected
                ? '주변 소리를 감지하면 여기에 알려드릴게요'
                : '서버에 연결하고 있습니다',
            style: const TextStyle(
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
