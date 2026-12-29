import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/services/call_clock.dart';
import '../../../core/services/voice_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/call_screen_config.dart';
import '../../../core/theme/call_theme.dart';
import '../../../shared/widgets/call_stage_views.dart';
import '../../fake_call/application/call_setup_provider.dart';
import '../../history/application/call_history_provider.dart';
import '../../settings/application/settings_provider.dart';

/// 통화 중 화면 — 통화시간·음성·종료를 맡고, 그리는 일은 [ActiveCallView]
/// 에 맡긴다. 대사는 화면에 띄우지 않고 TTS 로만 들린다.
class ActiveCallScreen extends ConsumerStatefulWidget {
  const ActiveCallScreen({super.key});

  @override
  ConsumerState<ActiveCallScreen> createState() => _ActiveCallScreenState();
}

class _ActiveCallScreenState extends ConsumerState<ActiveCallScreen>
    with WidgetsBindingObserver {
  late final DateTime Function() _now;
  late final DateTime _startedAt;
  Timer? _durationTimer;
  StreamSubscription<VoiceEvent>? _eventSub;

  int _elapsedSeconds = 0;
  bool _speakerOn = false;
  bool _micMuted = false;
  bool _showKeypad = false;
  bool _ending = false;
  bool _invalidSetup = false;

  VoiceService? _voiceService;

  @override
  void initState() {
    super.initState();

    final setup = ref.read(callSetupProvider);
    if (setup.caller == null || setup.scenario == null) {
      _invalidSetup = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.go(Routes.home);
      });
      return;
    }

    _now = ref.read(callClockProvider);
    _startedAt = _now();
    WidgetsBinding.instance.addObserver(this);
    _durationTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _refreshDuration(),
    );

    final voiceService = ref.read(voiceServiceProvider);
    _voiceService = voiceService;
    _eventSub = voiceService.events.listen(_onVoiceEvent);
    voiceService.start(scenarioId: setup.scenario!.id);
  }

  int _secondsAt(DateTime now) {
    final elapsed = now.difference(_startedAt).inSeconds;
    return elapsed < _elapsedSeconds ? _elapsedSeconds : elapsed;
  }

  void _refreshDuration() {
    if (!mounted || _ending) return;
    final seconds = _secondsAt(_now());
    if (seconds != _elapsedSeconds) setState(() => _elapsedSeconds = seconds);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshDuration();
  }

  void _onVoiceEvent(VoiceEvent event) {
    if (!mounted) return;
    // 대사(event.message)는 화면에 띄우지 않는다 — TTS 가 소리로만 전달한다.
    if (event.callEnded && !_ending) {
      setState(() => _ending = true);
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) _endCall();
      });
    }
  }

  void _endCall() {
    if (_voiceService == null) return;
    _ending = true;
    final endedAt = _now();
    _durationTimer?.cancel();
    // 음성 정지가 끝나기를 기다리면 오디오 백엔드가 느리거나 없는 환경에서
    // 화면 전환이 막히므로, 정리는 시작만 하고 즉시 전환한다.
    unawaited(_eventSub?.cancel());
    unawaited(_voiceService!.stop());
    _voiceService = null;
    // 기록 탭은 화면에서 뺐지만 적재는 계속한다 — 다시 보여주기로 하면
    // 탭만 되살리면 되도록.
    final setup = ref.read(callSetupProvider);
    ref
        .read(callHistoryProvider.notifier)
        .add(
          CallRecord(
            callerName: setup.caller?.name ?? '알 수 없음',
            scenarioTitle: setup.scenario?.title ?? '알 수 없음',
            endedAt: endedAt,
            durationSeconds: _secondsAt(endedAt),
          ),
        );
    ref.read(callSetupProvider.notifier).reset();
    // 실제 전화는 끊기면 원래 자리로 돌아간다. 중간 화면을 두지 않는다.
    if (mounted) context.go(Routes.home);
  }

  String get _formattedDuration {
    final minutes = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    _eventSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    // 공유 서비스의 스트림은 provider가 폐기할 때만 닫는다.
    unawaited(_voiceService?.stop());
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

    final caller = ref.watch(callSetupProvider).caller;
    final config = ref.watch(callScreenConfigProvider);
    final style = resolveCallStyle(context, config.styleMode);
    final colors = ref.watch(callBackgroundColorsProvider);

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
            child: ActiveCallView(
              style: style,
              config: config,
              name: caller?.name ?? '',
              number: caller?.phoneNumber ?? '',
              duration: _formattedDuration,
              micMuted: _micMuted,
              speakerOn: _speakerOn,
              showKeypad: _showKeypad,
              onToggleMic: () => setState(() => _micMuted = !_micMuted),
              onToggleSpeaker: () => setState(() => _speakerOn = !_speakerOn),
              onShowKeypad: () => setState(() => _showKeypad = true),
              onHideKeypad: () => setState(() => _showKeypad = false),
              onEnd: _ending ? null : _endCall,
            ),
          ),
        ),
      ),
    );
  }
}
