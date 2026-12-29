import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/application/settings_provider.dart';

/// Plays the incoming-call ringtone on loop and pulses haptic feedback
/// while a fake call is ringing.
class RingtoneService {
  RingtoneService({this._player});

  AudioPlayer? _player;
  int _generation = 0;
  bool _disposed = false;
  Timer? _hapticTimer;
  RingtoneMode? _mode;

  /// [mode] 에 따라 벨소리 루프와 주기 진동을 시작한다. 여러 번 불러도
  /// 안전하며, 이미 울리는 중이면 아무 일도 하지 않는다.
  Future<void> start({required RingtoneMode mode}) async {
    if (_mode != null || _disposed) return;
    final generation = ++_generation;
    _mode = mode;

    if (mode.playsSound) {
      try {
        final player = _player ??= AudioPlayer();
        await player.setReleaseMode(ReleaseMode.loop);
        if (generation != _generation) return;
        await player.play(AssetSource('audio/ringtone.wav'));
        // 재생 완료 응답이 정지보다 늦으면 다시 정지한다. 새 수신은 건드리지 않는다.
        if (!_disposed && _mode?.playsSound != true) await player.stop();
      } catch (_) {
        // 오디오 재생이 불가능한 환경(테스트 등)에서도 수신 화면은 동작해야 한다.
      }
    }

    if (generation != _generation || !mode.vibrates) return;

    HapticFeedback.vibrate();
    _hapticTimer?.cancel();
    _hapticTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      HapticFeedback.vibrate();
    });
  }

  /// Stops the ringtone and vibration.
  Future<void> stop() async {
    _generation++;
    _mode = null;
    _hapticTimer?.cancel();
    _hapticTimer = null;
    try {
      await _player?.stop();
    } catch (_) {
      // start()와 동일하게 오디오 미지원 환경 보호.
    }
  }

  /// Releases underlying resources. Call when the service is no longer
  /// needed (e.g. provider disposal).
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _generation++;
    _mode = null;
    _hapticTimer?.cancel();
    _hapticTimer = null;
    await _player?.dispose();
  }
}

/// Shared [RingtoneService] instance, disposed automatically with the
/// provider container.
final ringtoneServiceProvider = Provider<RingtoneService>((ref) {
  final service = RingtoneService();
  ref.onDispose(() {
    unawaited(service.dispose());
  });
  return service;
});
