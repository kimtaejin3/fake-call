import 'dart:async';

import 'package:ai_fake_call/core/services/ringtone_service.dart';
import 'package:ai_fake_call/features/settings/application/settings_provider.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Player implements AudioPlayer {
  late final ready = Completer<void>();
  late final started = Completer<void>();
  int plays = 0;
  bool ringing = false;

  @override
  Future<void> setReleaseMode(ReleaseMode releaseMode) => ready.future;

  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    plays++;
    await started.future;
    ringing = true;
  }

  @override
  Future<void> stop() async => ringing = false;

  @override
  Future<void> dispose() => stop();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Player player;
  late RingtoneService service;
  int pulses = 0;
  setUp(() {
    player = _Player();
    service = RingtoneService(player: player);
    pulses = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') pulses++;
          return null;
        });
  });
  testWidgets('벨소리 준비 중 거절 후 새 진동 전화가 오면 이전 벨은 시작하지 않는다', (tester) async {
    final pending = service.start(mode: RingtoneMode.soundAndVibration);
    await service.stop();
    await service.start(mode: RingtoneMode.vibrationOnly);
    player.ready.complete();
    player.started.complete();
    await pending;
    await tester.pump(const Duration(seconds: 2));
    await service.stop();
    expect(player.plays, 0);
    expect(pulses, 3);
  });
  testWidgets('응답 후 늦게 재생돼도 소리와 진동이 남지 않는다', (tester) async {
    player.ready.complete();
    final pending = service.start(mode: RingtoneMode.soundAndVibration);
    await tester.pump();
    expect(player.plays, 1);
    await service.stop();
    player.started.complete();
    await pending;
    await tester.pump(const Duration(seconds: 2));
    expect(player.ringing, isFalse);
    expect(pulses, 0);
  });
  testWidgets('재생 요청 중 끊고 무음으로 다시 받아도 이전 소리는 남지 않는다', (tester) async {
    player.ready.complete();
    final pending = service.start(mode: RingtoneMode.soundAndVibration);
    await tester.pump();
    await service.stop();
    await service.start(mode: RingtoneMode.silent);
    player.started.complete();
    await pending;
    expect(player.ringing, isFalse);
    expect(pulses, 0);
  });
  testWidgets('서비스 정리 후 준비가 끝나도 울리지 않는다', (tester) async {
    final pending = service.start(mode: RingtoneMode.soundAndVibration);
    await service.dispose();
    player.ready.complete();
    player.started.complete();
    await pending;
    expect(player.plays, 0);
    expect(pulses, 0);
  });
}
