import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/background_image_service.dart';
import '../../../core/storage/preferences.dart';
import '../../../core/theme/call_screen_config.dart';
import '../../../core/theme/call_theme.dart';

/// 수신 시 어떻게 알릴지.
enum RingtoneMode {
  /// 벨소리 + 진동.
  soundAndVibration('벨소리 + 진동'),

  /// 진동만. 기본값 — 가짜 통화는 대개 조용해야 하는 자리에서 쓰이고,
  /// 벨소리가 울리면 오히려 시선을 끈다.
  vibrationOnly('진동만'),

  /// 아무 소리도 진동도 없음.
  silent('무음');

  const RingtoneMode(this.label);

  /// 설정 화면에 보여줄 한국어 라벨.
  final String label;

  bool get playsSound => this == RingtoneMode.soundAndVibration;
  bool get vibrates => this != RingtoneMode.silent;
}

class RingtoneModeNotifier extends Notifier<RingtoneMode> {
  @override
  RingtoneMode build() {
    final saved = ref
        .watch(sharedPreferencesProvider)
        ?.getString(PrefKeys.ringtoneMode);
    if (saved == null) return RingtoneMode.vibrationOnly;
    // 저장된 값이 옛 버전 것이거나 손상됐을 수 있다 — 못 알아보면 기본값.
    for (final mode in RingtoneMode.values) {
      if (mode.name == saved) return mode;
    }
    return RingtoneMode.vibrationOnly;
  }

  void select(RingtoneMode mode) {
    state = mode;
    ref
        .read(sharedPreferencesProvider)
        ?.setString(PrefKeys.ringtoneMode, mode.name);
  }
}

/// 현재 벨소리 모드. 기기에 저장되어 앱을 다시 켜도 유지된다.
final ringtoneModeProvider =
    NotifierProvider<RingtoneModeNotifier, RingtoneMode>(
      RingtoneModeNotifier.new,
    );

class CallBackgroundNotifier extends Notifier<CallBackground> {
  @override
  CallBackground build() {
    final saved = ref
        .watch(sharedPreferencesProvider)
        ?.getString(PrefKeys.callBackground);
    for (final background in CallBackground.values) {
      if (background.name == saved) return background;
    }
    return CallBackground.purple;
  }

  void select(CallBackground background) {
    state = background;
    ref
        .read(sharedPreferencesProvider)
        ?.setString(PrefKeys.callBackground, background.name);
  }
}

/// 수신/통화 화면 배경. 기기에 저장되어 앱을 다시 켜도 유지된다.
final callBackgroundProvider =
    NotifierProvider<CallBackgroundNotifier, CallBackground>(
      CallBackgroundNotifier.new,
    );

class CallScreenConfigNotifier extends Notifier<CallScreenConfig> {
  @override
  CallScreenConfig build() {
    final saved = ref
        .watch(sharedPreferencesProvider)
        ?.getString(PrefKeys.callScreen);
    if (saved == null) return CallScreenConfig.defaults;
    try {
      return CallScreenConfig.fromJson(jsonDecode(saved));
    } on FormatException {
      return CallScreenConfig.defaults;
    }
  }

  void update(CallScreenConfig Function(CallScreenConfig) change) {
    state = change(state);
    ref
        .read(sharedPreferencesProvider)
        ?.setString(PrefKeys.callScreen, jsonEncode(state.toJson()));
  }

  /// 배경까지 포함해 처음 모습으로 되돌린다.
  void reset() {
    state = CallScreenConfig.defaults;
    ref.read(sharedPreferencesProvider)?.remove(PrefKeys.callScreen);
    ref.read(callBackgroundProvider.notifier).select(CallBackground.purple);
  }
}

/// 통화 화면 꾸미기 설정. 기기에 저장되어 앱을 다시 켜도 유지된다.
final callScreenConfigProvider =
    NotifierProvider<CallScreenConfigNotifier, CallScreenConfig>(
      CallScreenConfigNotifier.new,
    );

/// 지금 통화 화면에 깔 배경 색(위 → 아래). 직접 만든 색이 있으면 그것을,
/// 없으면 고른 프리셋을 쓴다.
final callBackgroundColorsProvider = Provider<List<Color>>((ref) {
  final custom = ref.watch(
    callScreenConfigProvider.select((c) => c.customColors),
  );
  return custom ?? ref.watch(callBackgroundProvider).colors;
});

/// 통화 화면 배경 사진. 고르지 않았으면 null.
final callBackgroundImageProvider = Provider<ImageProvider?>((ref) {
  final path = ref.watch(
    callScreenConfigProvider.select((c) => c.backgroundImagePath),
  );
  return path == null ? null : imageProviderForPath(path);
});
