import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/call_screen_config.dart';
import '../../core/theme/call_theme.dart';
import 'caller_avatar.dart';
import 'dial_pad.dart';

// 갤럭시(One UI) 수신/통화 중 화면.
//
// 위쪽에 프로필 원·이름·번호를 가운데 정렬로 크게 두고, 아래에 초록(받기)·
// 빨강(거절) 원 버튼을 좌우로 둔다. 받는 방식은 갤럭시 설정의 "전화 받는
// 제스처" 처럼 밀기/누르기 중 하나다. 통화 중 버튼은 원 배경 없이 아이콘과
// 글자만 놓는다.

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
          status: config.showCaption ? config.captionFor(CallStyle.galaxy) : '',
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 44),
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
        const SizedBox(height: 36),
        if (config.showSecondaryActions)
          Column(
            children: [
              Icon(
                Icons.keyboard_arrow_up,
                color: palette.textSecondary,
                size: 22,
              ),
              Text(
                '거절 메시지 보내기',
                style: TextStyle(color: palette.textSecondary, fontSize: 14),
              ),
            ],
          )
        else
          const SizedBox(height: 41),
        const SizedBox(height: 28),
      ],
    );
  }
}

/// 갤럭시 화면 위쪽: (프로필) + 이름 + 번호 + 상태 줄.
class GalaxyCallerHeader extends StatelessWidget {
  const GalaxyCallerHeader({
    super.key,
    required this.config,
    required this.name,
    required this.number,
    required this.status,
    this.compact = false,
  });

  final CallScreenConfig config;
  final String name;
  final String number;

  /// 이름 아래 줄. 수신 화면은 "휴대전화", 통화 중은 통화시간.
  final String status;

  /// 키패드가 올라와 위쪽을 접을 때.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    const style = CallStyle.galaxy;
    const palette = CallPalette.galaxy;
    final showAvatar = config.showAvatarFor(style) && !compact;
    final showNumber = config.showNumberFor(style) && number.isNotEmpty;
    final avatar = config.largeAvatar ? 148.0 : 96.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          SizedBox(height: compact ? 20 : (config.largeAvatar ? 40 : 64)),
          if (showAvatar) ...[
            CallerAvatar(
              name: name,
              size: avatar,
              variant: CallerAvatarVariant.call,
            ),
            const SizedBox(height: 22),
          ],
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: compact ? 26 : 34,
              fontWeight: FontWeight.w500,
              height: 1.2,
            ),
          ),
          if (showNumber) ...[
            const SizedBox(height: 6),
            Text(
              number,
              style: TextStyle(color: palette.textSecondary, fontSize: 17),
            ),
          ],
          if (status.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              status,
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 15,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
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
                          color: widget.color.withValues(alpha: (1 - t) * 0.7),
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
              child: Container(
                width: _size,
                height: _size,
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(color: Color(0x33000000), blurRadius: 10),
                  ],
                ),
                child: Transform.rotate(
                  angle: widget.icon == Icons.call
                      ? -progress * math.pi / 8
                      : 0,
                  child: Icon(widget.icon, color: Colors.white, size: 34),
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
    return Column(
      children: [
        GalaxyCallerHeader(
          config: config,
          name: name,
          number: number,
          status: duration,
          compact: showKeypad,
        ),
        const Spacer(),
        if (showKeypad)
          DialPad(palette: palette, onHide: onHideKeypad)
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                Row(
                  children: [
                    _GalaxyControl(
                      icon: Icons.radio_button_checked,
                      label: '통화 녹음',
                      onTap: () {},
                    ),
                    _GalaxyControl(
                      icon: Icons.videocam_outlined,
                      label: '영상 통화',
                      onTap: () {},
                    ),
                    _GalaxyControl(
                      icon: Icons.bluetooth,
                      label: '블루투스',
                      onTap: () {},
                    ),
                  ],
                ),
                const SizedBox(height: 26),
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
                      label: '음소거',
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
        const SizedBox(height: 40),
        SizedBox(
          width: palette.actionButtonSize,
          height: palette.actionButtonSize,
          child: Material(
            color: palette.decline,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onEnd,
              child: const Icon(Icons.call_end, color: Colors.white, size: 34),
            ),
          ),
        ),
        const SizedBox(height: 44),
      ],
    );
  }
}

/// 원 배경 없는 갤럭시 통화 중 버튼. 켜지면 아이콘 뒤로 반투명 원이 깔린다.
class _GalaxyControl extends StatelessWidget {
  const _GalaxyControl({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    const palette = CallPalette.galaxy;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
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
                child: Icon(icon, color: palette.textPrimary, size: 28),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(color: palette.textPrimary, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
