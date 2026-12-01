import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/call_screen_config.dart';
import '../../core/theme/call_theme.dart';
import 'caller_avatar.dart';
import 'dial_pad.dart';

// 갤럭시(One UI) 수신/통화 중 화면.
//
// 실제 One UI 6~7 캡처를 기준으로 맞췄다.
// - 수신: 맨 위 작은 "수신전화", 그 아래 큰 이름과 번호. 연락처 사진이 없으면
//   프로필 원이 없다. 아래쪽에 "통화 어시스트" 알약, 흰 원 안에 초록 수화기
//   (받기)·빨강 수화기(거절), 맨 아래 가운데 "메시지 보내기".
// - 통화 중: 맨 위 작은 수화기 아이콘 + 통화시간, 오른쪽 위 더보기(⋮).
//   반투명 둥근 판 안에 녹음·영상통화·블루투스 / 스피커·내 소리 차단·키패드,
//   그 아래 빨간 종료 원.

/// 갤럭시 수신 화면.
class GalaxyIncomingView extends StatelessWidget {
  const GalaxyIncomingView({
    super.key,
    required this.config,
    required this.name,
    required this.number,
    required this.onAccept,
    required this.onReject,
  });

  final CallScreenConfig config;
  final String name;
  final String number;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    const palette = CallPalette.galaxy;
    final swipe = config.answerMode == AnswerMode.swipe;
    return Column(
      children: [
        GalaxyCallerHeader(
          config: config,
          name: name,
          number: number,
          top: config.showCaption
              ? Text(
                  config.captionFor(CallStyle.galaxy),
                  style: TextStyle(color: palette.textPrimary, fontSize: 15),
                )
              : null,
        ),
        const Spacer(),
        if (config.showSecondaryActions) ...[
          const GalaxyAssistPill(),
          const SizedBox(height: 28),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 56),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GalaxyAnswerCircle(
                key: const ValueKey('galaxy-accept'),
                color: palette.accept,
                icon: Icons.call,
                draggable: swipe,
                onTriggered: onAccept,
              ),
              GalaxyAnswerCircle(
                key: const ValueKey('galaxy-decline'),
                color: palette.decline,
                icon: Icons.call_end,
                draggable: swipe,
                onTriggered: onReject,
              ),
            ],
          ),
        ),
        const SizedBox(height: 40),
        if (config.showSecondaryActions)
          Column(
            children: [
              Container(
                width: 28,
                height: 3,
                decoration: BoxDecoration(
                  color: palette.textSecondary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '메시지 보내기',
                style: TextStyle(color: palette.textPrimary, fontSize: 14),
              ),
            ],
          )
        else
          const SizedBox(height: 30),
        const SizedBox(height: 30),
      ],
    );
  }
}

/// 갤럭시 화면 위쪽: 작은 윗줄([top]) + 큰 이름 + 번호 (+ 프로필 사진 원).
///
/// 실제 갤럭시는 연락처 사진이 없으면 원을 그리지 않는다. 프로필을 켜면
/// 이름 아래에 사진 원이 놓인다.
class GalaxyCallerHeader extends StatelessWidget {
  const GalaxyCallerHeader({
    super.key,
    required this.config,
    required this.name,
    required this.number,
    this.top,
    this.compact = false,
  });

  final CallScreenConfig config;
  final String name;
  final String number;

  /// 이름 위 작은 줄. 수신 화면은 "수신전화", 통화 중은 수화기 + 통화시간.
  final Widget? top;

  /// 키패드가 올라와 위쪽을 접을 때.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    const style = CallStyle.galaxy;
    const palette = CallPalette.galaxy;
    final showAvatar = config.showAvatarFor(style) && !compact;
    final showNumber = config.showNumberFor(style) && number.isNotEmpty;
    final avatar = config.largeAvatar ? 150.0 : 104.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          SizedBox(height: compact ? 16 : 40),
          SizedBox(height: 22, child: Center(child: top)),
          SizedBox(height: compact ? 10 : 22),
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: compact ? 28 : 36,
              fontWeight: FontWeight.w400,
              height: 1.2,
            ),
          ),
          if (showNumber) ...[
            const SizedBox(height: 8),
            Text(
              number,
              style: TextStyle(color: palette.textSecondary, fontSize: 16),
            ),
          ],
          if (showAvatar) ...[
            SizedBox(height: config.largeAvatar ? 36 : 48),
            CallerAvatar(
              name: name,
              size: avatar,
              variant: CallerAvatarVariant.call,
            ),
          ],
        ],
      ),
    );
  }
}

/// One UI 6.1 부터 수신·통화 화면에 뜨는 "통화 어시스트" 알약. 모양만 낸다.
class GalaxyAssistPill extends StatelessWidget {
  const GalaxyAssistPill({super.key});

  @override
  Widget build(BuildContext context) {
    const palette = CallPalette.galaxy;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0x26FFFFFF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, color: palette.textPrimary, size: 16),
          const SizedBox(width: 6),
          Text(
            '통화 어시스트',
            style: TextStyle(color: palette.textPrimary, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

/// 갤럭시 수신 화면의 받기/거절 원.
///
/// [draggable] 이면 원을 끌어 바깥 고리를 넘긴 뒤 놓아야 실행되고, 아니면
/// 한 번 누르면 된다. 가만히 있을 때 원 둘레로 고리가 퍼져 나가며 누를
/// 곳을 알려준다.
class GalaxyAnswerCircle extends StatefulWidget {
  const GalaxyAnswerCircle({
    super.key,
    required this.color,
    required this.icon,
    required this.draggable,
    required this.onTriggered,
  });

  final Color color;
  final IconData icon;
  final bool draggable;
  final VoidCallback onTriggered;

  @override
  State<GalaxyAnswerCircle> createState() => _GalaxyAnswerCircleState();
}

class _GalaxyAnswerCircleState extends State<GalaxyAnswerCircle>
    with TickerProviderStateMixin {
  static const double _size = 76;

  /// 이만큼 끌고 놓으면 실행.
  static const double _threshold = 96;

  Offset _drag = Offset.zero;
  bool _dragging = false;
  bool _done = false;

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();

  late final AnimationController _snap =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 200),
      )..addListener(() {
        setState(() => _drag = _snapFrom * (1 - _snap.value));
      });
  Offset _snapFrom = Offset.zero;

  @override
  void dispose() {
    _pulse.dispose();
    _snap.dispose();
    super.dispose();
  }

  void _trigger() {
    if (_done) return;
    _done = true;
    widget.onTriggered();
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (_done) return;
    _snap.stop();
    setState(() {
      _dragging = true;
      final next = _drag + d.delta;
      // 고리 바깥으로 너무 멀리 끌려가지 않게.
      _drag = next.distance > _threshold * 1.3
          ? Offset.fromDirection(next.direction, _threshold * 1.3)
          : next;
    });
  }

  void _onPanEnd(DragEndDetails d) {
    if (_done) return;
    if (_drag.distance >= _threshold) {
      _trigger();
      return;
    }
    setState(() => _dragging = false);
    _snapFrom = _drag;
    _snap.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_drag.distance / _threshold).clamp(0.0, 1.0);
    // 원과 고리가 화면 밖으로 넘치지 않도록 실제 자리는 원 크기만 차지하고,
    // 고리는 겹쳐 그린다.
    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // 끄는 동안: 넘겨야 할 경계 고리.
          if (widget.draggable && _dragging)
            Positioned(
              left: _size / 2 - _threshold - _size / 2,
              top: _size / 2 - _threshold - _size / 2,
              child: IgnorePointer(
                child: Container(
                  width: (_threshold + _size / 2) * 2,
                  height: (_threshold + _size / 2) * 2,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(
                        alpha: 0.25 + 0.5 * progress,
                      ),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          // 가만히 있을 때: 퍼져 나가는 고리.
          if (!_dragging)
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (context, _) {
                  final t = _pulse.value;
                  final scale = 1 + 0.55 * Curves.easeOut.transform(t);
                  return Transform.scale(
                    scale: scale,
                    child: Container(
                      width: _size,
                      height: _size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: (1 - t) * 0.6),
                          width: 2,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          Transform.translate(
            offset: _drag,
            child: GestureDetector(
              onTap: widget.draggable ? null : _trigger,
              onPanUpdate: widget.draggable ? _onPanUpdate : null,
              onPanEnd: widget.draggable ? _onPanEnd : null,
              // 실제 갤럭시처럼 평소엔 흰 원 + 색 수화기, 끌수록 원이 그
              // 색으로 차오르고 수화기는 흰색이 된다.
              child: Container(
                width: _size,
                height: _size,
                decoration: BoxDecoration(
                  color: Color.lerp(Colors.white, widget.color, progress),
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(color: Color(0x26000000), blurRadius: 10),
                  ],
                ),
                child: Transform.rotate(
                  angle: widget.icon == Icons.call
                      ? -progress * math.pi / 8
                      : 0,
                  child: Icon(
                    widget.icon,
                    color: Color.lerp(widget.color, Colors.white, progress),
                    size: 34,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 갤럭시 통화 중 화면.
class GalaxyActiveView extends StatelessWidget {
  const GalaxyActiveView({
    super.key,
    required this.config,
    required this.name,
    required this.number,
    required this.duration,
    required this.micMuted,
    required this.speakerOn,
    required this.showKeypad,
    required this.onToggleMic,
    required this.onToggleSpeaker,
    required this.onShowKeypad,
    required this.onHideKeypad,
    required this.onEnd,
  });

  final CallScreenConfig config;
  final String name;
  final String number;
  final String duration;
  final bool micMuted;
  final bool speakerOn;
  final bool showKeypad;
  final VoidCallback onToggleMic;
  final VoidCallback onToggleSpeaker;
  final VoidCallback onShowKeypad;
  final VoidCallback onHideKeypad;
  final VoidCallback? onEnd;

  @override
  Widget build(BuildContext context) {
    const palette = CallPalette.galaxy;
    return Stack(
      children: [
        Column(
          children: [
            GalaxyCallerHeader(
              config: config,
              name: name,
              number: number,
              compact: showKeypad,
              top: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.call, color: palette.textPrimary, size: 15),
                  const SizedBox(width: 5),
                  Text(
                    duration,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 15,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            if (showKeypad)
              DialPad(palette: palette, onHide: onHideKeypad)
            else ...[
              if (config.showSecondaryActions) ...[
                const GalaxyAssistPill(),
                const SizedBox(height: 16),
              ],
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  color: const Color(0x1FFFFFFF),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _GalaxyControl(
                          icon: Icons.fiber_manual_record_outlined,
                          label: '녹음',
                          onTap: () {},
                        ),
                        _GalaxyControl(
                          icon: Icons.videocam_outlined,
                          label: '영상통화',
                          // 상대가 영상통화를 못 받을 때처럼 흐리게.
                          enabled: false,
                          onTap: () {},
                        ),
                        _GalaxyControl(
                          icon: Icons.bluetooth,
                          label: '블루투스',
                          onTap: () {},
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _GalaxyControl(
                          icon: Icons.volume_up_outlined,
                          label: '스피커',
                          active: speakerOn,
                          onTap: onToggleSpeaker,
                        ),
                        _GalaxyControl(
                          icon: Icons.mic_off_outlined,
                          label: '내 소리 차단',
                          active: micMuted,
                          onTap: onToggleMic,
                        ),
                        _GalaxyControl(
                          icon: Icons.dialpad,
                          label: '키패드',
                          onTap: onShowKeypad,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 32),
            SizedBox(
              width: palette.actionButtonSize,
              height: palette.actionButtonSize,
              child: Material(
                color: palette.decline,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onEnd,
                  child: const Icon(
                    Icons.call_end,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
        // 오른쪽 위 더보기.
        Positioned(
          top: 36,
          right: 12,
          child: Icon(Icons.more_vert, color: palette.textPrimary, size: 24),
        ),
      ],
    );
  }
}

/// 통화 중 판 안의 버튼: 원 배경 없이 아이콘과 글자. 켜지면 아이콘 뒤로
/// 밝은 원이 깔린다.
class _GalaxyControl extends StatelessWidget {
  const _GalaxyControl({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    const palette = CallPalette.galaxy;
    final color = enabled
        ? palette.textPrimary
        : palette.textPrimary.withValues(alpha: 0.4);
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: palette.controlButtonSize,
                height: palette.controlButtonSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? palette.controlActive : null,
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(color: color, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
