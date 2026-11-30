import 'package:flutter/material.dart';

import '../../core/theme/call_theme.dart';

/// iOS 잠금 화면 수신의 "밀어서 응답하기" 슬라이더.
///
/// 잠금 상태의 아이폰은 거절·응답 버튼 대신 이 슬라이더 하나만 보여준다.
/// 손잡이를 오른쪽 끝까지 밀면 응답, 중간에 놓으면 제자리로 돌아간다.
/// 거절 수단이 없는 것도 실제와 같다(실제로는 측면 버튼으로 끊는다) — 앱에서는
/// 받은 뒤 종료하면 된다.
class IosSlideToAnswer extends StatefulWidget {
  const IosSlideToAnswer({
    super.key,
    required this.palette,
    required this.onAccept,
    this.width = 320,
  });

  final CallPalette palette;
  final VoidCallback onAccept;
  final double width;

  @override
  State<IosSlideToAnswer> createState() => _IosSlideToAnswerState();
}

class _IosSlideToAnswerState extends State<IosSlideToAnswer>
    with TickerProviderStateMixin {
  static const double _height = 76;
  static const double _inset = 6;
  static const double _knob = _height - _inset * 2;

  double _drag = 0;
  bool _done = false;

  /// 글자 위를 지나가는 빛. 실제 iOS 문구도 이렇게 반짝이며 밀 방향을 알려준다.
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  /// 손을 뗐을 때 제자리로 돌아가는 움직임.
  late final AnimationController _snap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  )..addListener(() => setState(() => _drag = _snapFrom * (1 - _snap.value)));
  double _snapFrom = 0;

  double get _maxDrag => widget.width - _knob - _inset * 2;

  @override
  void dispose() {
    _shimmer.dispose();
    _snap.dispose();
    super.dispose();
  }

  void _onUpdate(DragUpdateDetails d) {
    if (_done) return;
    _snap.stop();
    setState(() => _drag = (_drag + d.delta.dx).clamp(0, _maxDrag));
  }

  void _onEnd(DragEndDetails d) {
    if (_done) return;
    final flung = (d.primaryVelocity ?? 0) > 900 && _drag > _maxDrag * 0.4;
    if (_drag >= _maxDrag * 0.85 || flung) {
      setState(() {
        _drag = _maxDrag;
        _done = true;
      });
      widget.onAccept();
      return;
    }
    _snapFrom = _drag;
    _snap.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final progress = _maxDrag <= 0 ? 0.0 : _drag / _maxDrag;
    return SizedBox(
      width: widget.width,
      height: _height,
      child: Stack(
        children: [
          // 트랙: 반투명 흰 알약.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0x33FFFFFF),
                borderRadius: BorderRadius.circular(_height / 2),
              ),
            ),
          ),
          // 문구: 손잡이를 밀수록 흐려진다.
          Positioned.fill(
            left: _knob + _inset,
            child: Opacity(
              opacity: (1 - progress * 1.6).clamp(0, 1),
              child: Center(
                child: AnimatedBuilder(
                  animation: _shimmer,
                  builder: (context, child) => ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (rect) {
                      final t = _shimmer.value * 2 - 0.5;
                      return LinearGradient(
                        colors: const [
                          Color(0x99FFFFFF),
                          Color(0xFFFFFFFF),
                          Color(0x99FFFFFF),
                        ],
                        stops: [t - 0.2, t, t + 0.2],
                      ).createShader(rect);
                    },
                    child: child,
                  ),
                  child: const Text(
                    '밀어서 응답하기',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w400),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: _inset + _drag,
            top: _inset,
            child: GestureDetector(
              key: const ValueKey('slide-to-answer-knob'),
              onHorizontalDragUpdate: _onUpdate,
              onHorizontalDragEnd: _onEnd,
              child: Container(
                width: _knob,
                height: _knob,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.call,
                  color: widget.palette.accept,
                  size: 32,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 안드로이드(픽셀) 잠금 화면 수신의 "위로 밀어서 받기" 버튼.
///
/// 가운데 원형 전화 버튼을 위로 밀면 받고, 아래로 밀면 거절한다. 가만히
/// 있으면 버튼이 살짝 튀어 올라 밀 방향을 알려준다 — 실제 화면도 그렇다.
class AndroidSwipeToAnswer extends StatefulWidget {
  const AndroidSwipeToAnswer({
    super.key,
    required this.palette,
    required this.onAccept,
    required this.onReject,
  });

  final CallPalette palette;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  State<AndroidSwipeToAnswer> createState() => _AndroidSwipeToAnswerState();
}

class _AndroidSwipeToAnswerState extends State<AndroidSwipeToAnswer>
    with TickerProviderStateMixin {
  static const double _size = 76;
  static const double _threshold = 90;
  static const double _range = 130;

  double _drag = 0; // 위가 음수.
  bool _done = false;

  late final AnimationController _hint = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  late final AnimationController _snap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  )..addListener(() => setState(() => _drag = _snapFrom * (1 - _snap.value)));
  double _snapFrom = 0;

  @override
  void dispose() {
    _hint.dispose();
    _snap.dispose();
    super.dispose();
  }

  void _onUpdate(DragUpdateDetails d) {
    if (_done) return;
    _snap.stop();
    setState(() => _drag = (_drag + d.delta.dy).clamp(-_range, _range));
  }

  void _onEnd(DragEndDetails d) {
    if (_done) return;
    final v = d.primaryVelocity ?? 0;
    if (_drag <= -_threshold || (v < -900 && _drag < -30)) {
      _done = true;
      widget.onAccept();
      return;
    }
    if (_drag >= _threshold || (v > 900 && _drag > 30)) {
      _done = true;
      widget.onReject();
      return;
    }
    _snapFrom = _drag;
    _snap.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final up = (-_drag / _threshold).clamp(0.0, 1.0);
    final down = (_drag / _threshold).clamp(0.0, 1.0);
    final color = Color.lerp(
      Color.lerp(Colors.white, palette.accept, up),
      palette.decline,
      down,
    )!;
    final iconColor = (up > 0.5 || down > 0.5) ? Colors.white : palette.accept;

    return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Opacity(
            opacity: 1 - down,
            child: Text(
              '위로 스와이프하여 전화 받기',
              style: TextStyle(color: palette.textPrimary, fontSize: 15),
            ),
          ),
          const SizedBox(height: 8),
          AnimatedBuilder(
            animation: _hint,
            builder: (context, _) {
              // 쉬고 있을 때만 위쪽 화살표가 차례로 밝아진다.
              final idle = _drag == 0;
              return Column(
                children: [
                  for (var i = 0; i < 3; i++)
                    Icon(
                      Icons.keyboard_arrow_up,
                      size: 22,
                      color: palette.textPrimary.withValues(
                        alpha: idle
                            ? 0.25 + 0.6 * _pulse(_hint.value, 2 - i)
                            : 0.15,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 6),
          AnimatedBuilder(
            animation: _hint,
            builder: (context, child) {
              final bounce = _drag == 0 ? -10 * _bounce(_hint.value) : 0.0;
              return Transform.translate(
                offset: Offset(0, _drag + bounce),
                child: child,
              );
            },
            child: GestureDetector(
              key: const ValueKey('swipe-to-answer-button'),
              onVerticalDragUpdate: _onUpdate,
              onVerticalDragEnd: _onEnd,
              child: Container(
                width: _size,
                height: _size,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(color: Color(0x40000000), blurRadius: 12),
                  ],
                ),
                child: Transform.rotate(
                  angle: down * 2.36,
                  child: Icon(Icons.call, color: iconColor, size: 34),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Opacity(
            opacity: 1 - up,
            child: Text(
              '아래로 스와이프하여 거절',
              style: TextStyle(color: palette.textSecondary, fontSize: 14),
            ),
          ),
        ],
    );
  }

  /// 0~1 주기 [t] 에서 [index] 번째 화살표가 밝아지는 정도.
  static double _pulse(double t, int index) {
    final center = 0.15 + index * 0.18;
    final d = (t - center).abs();
    return (1 - d / 0.18).clamp(0.0, 1.0);
  }

  /// 주기 앞쪽에서 한 번 톡 튀어 오르는 곡선.
  static double _bounce(double t) {
    if (t > 0.35) return 0;
    final x = t / 0.35;
    return 4 * x * (1 - x);
  }
}
