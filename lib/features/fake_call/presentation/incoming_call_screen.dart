import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/services/call_clock.dart';
import '../../../core/services/ringtone_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/call_screen_config.dart';
import '../../../core/theme/call_theme.dart';
import '../../../shared/widgets/call_stage_views.dart';
import '../../../shared/widgets/soft_orb.dart';
import '../../settings/application/settings_provider.dart';
import '../application/call_setup_provider.dart';

/// 전체화면 수신 플로우: 지연 카운트다운 단계 → 시스템 전화 UI 를 흉내낸
/// 수신 단계(벨소리 + 거절/응답).
///
/// 두 단계의 톤이 다른 건 의도한 것이다. 카운트다운은 사용자만 보는 앱 화면이라
/// 앱의 파스텔을 그대로 쓰고, 수신 단계는 옆 사람에게 보여야 하는 화면이라
/// iOS/Android 시스템 전화 UI 를 따라 다크로 전환한다 — 실제 전화가 올 때
/// 화면이 통째로 바뀌는 것과 같은 인상을 준다.
class IncomingCallScreen extends ConsumerStatefulWidget {
  const IncomingCallScreen({super.key});

  @override
  ConsumerState<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

enum _Stage { waiting, ringing }

/// [ringAt] 까지 남은 초. 이미 지났으면 0.
///
/// 남은 시간을 틱마다 1씩 빼지 않고 벽시계로 계산하는 이유: 앱이 백그라운드로
/// 내려가면 OS 가 프로세스를 재우고 Timer 도 멈춘다. 빼기 방식이면 그동안
/// 흐른 시간이 통째로 사라져서, 30초를 걸어두고 잠깐 다른 앱을 보다 돌아오면
/// 여전히 30초가 남아 있다. 마감시각을 들고 있으면 자는 동안 흐른 시간도
/// 그대로 반영된다.
@visibleForTesting
int remainingSecondsUntil(DateTime ringAt, DateTime now) {
  final ms = ringAt.difference(now).inMilliseconds;
  if (ms <= 0) return 0;
  return (ms / 1000).ceil();
}

class _IncomingCallScreenState extends ConsumerState<IncomingCallScreen>
    with WidgetsBindingObserver {
  _Stage _stage = _Stage.waiting;

  /// 벨이 울려야 하는 시각. 지연이 없으면 null.
  DateTime? _ringAt;
  late final DateTime Function() _now;
  int _remainingSeconds = 0;
  Timer? _countdownTimer;
  bool _ringtoneStarted = false;
  bool _invalidSetup = false;
  RingtoneService? _ringtone;

  @override
  void initState() {
    super.initState();

    final setup = ref.read(callSetupProvider);
    if (setup.caller == null) {
      _invalidSetup = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.go(Routes.home);
      });
      return;
    }

    final delaySeconds = setup.delay?.seconds ?? 0;
    if (delaySeconds <= 0) {
      _startRinging();
      return;
    }

    WidgetsBinding.instance.addObserver(this);
    _now = ref.read(callClockProvider);
    _ringAt = _now().add(Duration(seconds: delaySeconds));
    _remainingSeconds = delaySeconds;
    // 1초보다 자주 확인한다. 마감시각과 틱이 어긋나 표시가 한 박자 늦게
    // 바뀌는 걸 줄인다.
    _countdownTimer = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => _tick(),
    );
  }

  /// 남은 시간을 다시 계산하고, 다 됐으면 벨을 울린다.
  void _tick() {
    if (!mounted) return;
    final ringAt = _ringAt;
    if (ringAt == null || _stage == _Stage.ringing) return;

    final remaining = remainingSecondsUntil(ringAt, _now());
    if (remaining != _remainingSeconds) {
      setState(() => _remainingSeconds = remaining);
    }
    if (remaining <= 0) {
      _countdownTimer?.cancel();
      _startRinging();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 백그라운드에 있는 동안 Timer 는 멈춰 있었다. 돌아오자마자 다시 계산해서,
    // 그 사이 마감시각이 지났으면 곧바로 울린다.
    if (state == AppLifecycleState.resumed) _tick();
  }

  void _startRinging() {
    if (!mounted) return;
    setState(() => _stage = _Stage.ringing);
    _ringtoneStarted = true;
    _ringtone = ref.read(ringtoneServiceProvider);
    unawaited(_ringtone!.start(mode: ref.read(ringtoneModeProvider)));
  }

  // 벨소리 정지가 끝나기를 기다렸다가 화면을 전환하면 오디오 백엔드가 느리거나
  // 없는 환경에서 내비게이션이 막히므로, 정지는 시작만 하고 즉시 전환한다.
  void _stopRingtone() {
    if (_ringtoneStarted) {
      _ringtoneStarted = false;
      unawaited(_ringtone?.stop());
    }
  }

  void _cancelDuringWait() {
    // 화면 전환 애니메이션 중에도 마감 틱이나 복귀 알림이 올 수 있다.
    _countdownTimer?.cancel();
    _ringAt = null;
    _stopRingtone();
    ref.read(callSetupProvider.notifier).reset();
    context.go(Routes.home);
  }

  void _reject() {
    _stopRingtone();
    ref.read(callSetupProvider.notifier).reset();
    context.go(Routes.home);
  }

  void _accept() {
    _stopRingtone();
    context.go(Routes.activeCall);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _stopRingtone();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_invalidSetup) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: SizedBox.shrink(),
      );
    }

    if (_stage == _Stage.waiting) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: _buildWaitingStage()),
      );
    }

    final caller = ref.watch(callSetupProvider).caller;
    final config = ref.watch(callScreenConfigProvider);
    final style = resolveCallStyle(context, config.styleMode);
    final colors = ref.watch(callBackgroundColorsProvider);

    // 어두운 통화 화면 위에서는 상태바 아이콘이 밝아야 한다.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: colors.last,
        body: CallBackgroundView(
          colors: colors,
          direction: config.gradientDirection,
          animated: config.animatedBackground,
          image: ref.watch(callBackgroundImageProvider),
          child: SafeArea(
            child: IncomingCallView(
              style: style,
              config: config,
              name: caller?.name ?? '',
              number: caller?.phoneNumber ?? '',
              onAccept: _accept,
              onReject: _reject,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWaitingStage() {
    // SizedBox 로 가로를 강제하는 이유: Column 은 세로만 꽉 채우고 가로는
    // 가장 넓은 자식에 맞춰 줄어든다. 그대로 두면 좁은 덩어리가 화면
    // 왼쪽에 붙어 가운데 정렬이 깨진다.
    return SizedBox(
      width: double.infinity,
      child: Column(
        children: [
          const Spacer(flex: 3),
          const SoftOrb(size: 120, showFace: true),
          const SizedBox(height: 28),
          Text(
            '$_remainingSeconds',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 64,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            '초 후 전화가 옵니다',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
          ),
          const Spacer(flex: 4),
          TextButton(
            onPressed: _cancelDuringWait,
            child: const Text(
              '취소',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
