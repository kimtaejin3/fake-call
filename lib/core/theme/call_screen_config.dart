import 'package:flutter/material.dart';

import 'call_theme.dart';

/// 통화 화면 모양을 기기 따라 정할지, 직접 고를지.
enum CallStyleMode {
  /// 기본값. 기기 OS 에 맞춘다 — 아이폰이면 아이폰형, 그 외는 안드로이드형.
  auto('기기에 맞춤'),
  ios('아이폰형'),
  // 화면에 다른 플랫폼 제품명을 쓰지 않는다(App Store 가이드라인 2.3.10).
  galaxy('안드로이드형 A'),
  android('안드로이드형 B');

  const CallStyleMode(this.label);

  /// 설정 화면에 보여줄 한국어 라벨.
  final String label;
}

/// 전화가 왔을 때 어떻게 받는 화면인지.
///
/// 아이폰·픽셀은 잠금이 풀려 있으면 버튼 두 개, 잠겨 있으면 밀어서 받는
/// 화면을 보여준다. 갤럭시는 잠금과 상관없이 설정(전화 받기 및 끊기 >
/// 전화 받는 제스처)에서 "밀기"와 "누르기" 중 하나를 고른다.
enum AnswerMode {
  /// 기본값. 거절·응답 버튼 두 개.
  buttons,

  /// 잠금 화면처럼 밀어서 받기. 아이폰은 가로 슬라이더, 안드로이드는 위로
  /// 밀어 올리는 버튼.
  swipe;

  String labelFor(CallStyle style) {
    if (style == CallStyle.galaxy) {
      return this == AnswerMode.buttons ? '눌러서 받기' : '밀어서 받기';
    }
    switch (this) {
      case AnswerMode.buttons:
        return '버튼 두 개';
      case AnswerMode.swipe:
        return style == CallStyle.ios ? '밀어서 응답' : '위로 밀어서 받기';
    }
  }

  String descriptionFor(CallStyle style) {
    if (style == CallStyle.galaxy) {
      return this == AnswerMode.buttons
          ? '수화기 버튼을 한 번 눌러서'
          : '수화기 버튼을 끌어서 (기본)';
    }
    switch (this) {
      case AnswerMode.buttons:
        return '잠금이 풀린 폰에 전화가 온 모습';
      case AnswerMode.swipe:
        return '잠긴 폰에 전화가 온 모습';
    }
  }
}

/// 모드와 기기를 보고 실제로 그릴 [CallStyle] 을 정한다.
CallStyle resolveCallStyle(BuildContext context, CallStyleMode mode) {
  switch (mode) {
    case CallStyleMode.auto:
      return callStyleOf(context);
    case CallStyleMode.ios:
      return CallStyle.ios;
    case CallStyleMode.galaxy:
      return CallStyle.galaxy;
    case CallStyleMode.android:
      return CallStyle.android;
  }
}

/// 사용자가 꾸민 통화 화면 설정 한 벌.
///
/// 요소를 자유롭게 끌어다 놓는 편집기 대신, 진짜 전화 화면의 틀은 지키고
/// 그 안의 요소를 켜고 끄거나 문구를 바꾸게 한다. 마음대로 배치한 화면은
/// 옆 사람 눈에 "앱"으로 보이기 때문이다.
///
/// `null` 인 값은 "스타일 기본값을 따른다"는 뜻이다. 모양마다
/// 원래 보여주는 요소가 달라서(아이폰은 아바타·번호 없음), 사용자가 직접
/// 건드리지 않은 항목은 스타일을 바꿀 때 그 스타일다운 모습으로 따라간다.
@immutable
class CallScreenConfig {
  const CallScreenConfig({
    this.styleMode = CallStyleMode.auto,
    this.caption,
    this.showCaption = true,
    this.showNumber,
    this.number = '',
    this.showAvatar,
    this.showSecondaryActions = true,
    this.customColors,
    this.answerMode = AnswerMode.buttons,
    this.gradientDirection = GradientDirection.diagonal,
    this.animatedBackground = false,
    this.backgroundImagePath,
    this.largeAvatar = false,
    this.iosPoster = false,
  });

  final CallStyleMode styleMode;

  /// 이름 위(아이폰) 또는 맨 위(안드로이드) 문구. null 이면 스타일 기본값.
  final String? caption;
  final bool showCaption;

  /// 이름 아래 전화번호 표시. null 이면 스타일 기본값.
  final bool? showNumber;

  /// 보여줄 번호. 비어 있으면 이름에서 만든 번호를 쓴다.
  final String number;

  /// 이니셜 프로필 원. null 이면 스타일 기본값.
  final bool? showAvatar;

  /// 수신 화면의 "메시지 보내기"·"음성 사서함" 같은 보조 버튼.
  final bool showSecondaryActions;

  /// 직접 만든 배경 그라데이션 색(2~4개, 흐르는 순서대로). null 이면 프리셋.
  final List<Color>? customColors;

  /// 수신 화면에서 받는 방식.
  final AnswerMode answerMode;

  /// 배경 그라데이션 방향. 프리셋에도 적용된다.
  final GradientDirection gradientDirection;

  /// 배경 그라데이션이 천천히 움직인다. 갤럭시 기본 통화 배경이 이렇다.
  final bool animatedBackground;

  /// 갤러리에서 고른 배경 사진(앱 안에 복사해 둔 경로). 있으면 그라데이션
  /// 대신 깐다.
  final String? backgroundImagePath;

  /// 프로필 원을 크게. 갤럭시 통화 배경 "레이아웃" 의 큰 프로필과 같다.
  final bool largeAvatar;

  /// 아이폰형에서 연락처 포스터처럼 이름을 크게, 이니셜을 화면 가득.
  final bool iosPoster;

  /// 직접 만든 그라데이션에 쓸 수 있는 색 개수.
  static const minGradientColors = 2;
  static const maxGradientColors = 4;

  static const defaults = CallScreenConfig();

  static String defaultCaptionFor(CallStyle style) {
    switch (style) {
      case CallStyle.ios:
        return '휴대전화';
      case CallStyle.android:
        return '수신 전화';
      case CallStyle.galaxy:
        return '수신전화';
    }
  }

  String captionFor(CallStyle style) {
    final text = caption?.trim();
    return (text == null || text.isEmpty) ? defaultCaptionFor(style) : text;
  }

  bool showNumberFor(CallStyle style) => showNumber ?? style != CallStyle.ios;

  /// 아이폰·갤럭시는 연락처 사진이 없으면 원을 그리지 않는다.
  bool showAvatarFor(CallStyle style) =>
      showAvatar ?? style == CallStyle.android;

  /// [fallback] 은 발신자에 딸린 번호.
  String numberOr(String fallback) {
    final text = number.trim();
    return text.isEmpty ? fallback : text;
  }

  CallScreenConfig copyWith({
    CallStyleMode? styleMode,
    String? Function()? caption,
    bool? showCaption,
    bool? Function()? showNumber,
    String? number,
    bool? Function()? showAvatar,
    bool? showSecondaryActions,
    List<Color>? Function()? customColors,
    AnswerMode? answerMode,
    GradientDirection? gradientDirection,
    bool? animatedBackground,
    String? Function()? backgroundImagePath,
    bool? largeAvatar,
    bool? iosPoster,
  }) {
    return CallScreenConfig(
      styleMode: styleMode ?? this.styleMode,
      caption: caption != null ? caption() : this.caption,
      showCaption: showCaption ?? this.showCaption,
      showNumber: showNumber != null ? showNumber() : this.showNumber,
      number: number ?? this.number,
      showAvatar: showAvatar != null ? showAvatar() : this.showAvatar,
      showSecondaryActions: showSecondaryActions ?? this.showSecondaryActions,
      customColors: customColors != null ? customColors() : this.customColors,
      answerMode: answerMode ?? this.answerMode,
      gradientDirection: gradientDirection ?? this.gradientDirection,
      animatedBackground: animatedBackground ?? this.animatedBackground,
      backgroundImagePath: backgroundImagePath != null
          ? backgroundImagePath()
          : this.backgroundImagePath,
      largeAvatar: largeAvatar ?? this.largeAvatar,
      iosPoster: iosPoster ?? this.iosPoster,
    );
  }

  Map<String, Object?> toJson() => {
    'styleMode': styleMode.name,
    'caption': caption,
    'showCaption': showCaption,
    'showNumber': showNumber,
    'number': number,
    'showAvatar': showAvatar,
    'showSecondaryActions': showSecondaryActions,
    'customColors': customColors?.map((c) => c.toARGB32()).toList(),
    'answerMode': answerMode.name,
    'gradientDirection': gradientDirection.name,
    'animatedBackground': animatedBackground,
    'backgroundImagePath': backgroundImagePath,
    'largeAvatar': largeAvatar,
    'iosPoster': iosPoster,
  };

  /// 저장된 값이 옛 버전 것이거나 손상됐어도 죽지 않는다 — 못 읽는 항목은
  /// 기본값으로 둔다.
  factory CallScreenConfig.fromJson(Object? json) {
    if (json is! Map) return defaults;
    T? read<T>(String key) {
      final value = json[key];
      return value is T ? value : null;
    }

    final modeName = read<String>('styleMode');
    final mode = CallStyleMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => CallStyleMode.auto,
    );
    final answerName = read<String>('answerMode');
    final answer = AnswerMode.values.firstWhere(
      (m) => m.name == answerName,
      orElse: () => AnswerMode.buttons,
    );
    final directionName = read<String>('gradientDirection');
    final direction = GradientDirection.values.firstWhere(
      (d) => d.name == directionName,
      orElse: () => GradientDirection.diagonal,
    );
    final rawColors = read<List>('customColors');
    final colors = rawColors?.whereType<int>().map(Color.new).toList();

    return CallScreenConfig(
      styleMode: mode,
      caption: read<String>('caption'),
      showCaption: read<bool>('showCaption') ?? true,
      showNumber: read<bool>('showNumber'),
      number: read<String>('number') ?? '',
      showAvatar: read<bool>('showAvatar'),
      showSecondaryActions: read<bool>('showSecondaryActions') ?? true,
      customColors:
          (colors != null &&
              colors.length >= minGradientColors &&
              colors.length <= maxGradientColors)
          ? colors
          : null,
      answerMode: answer,
      gradientDirection: direction,
      animatedBackground: read<bool>('animatedBackground') ?? false,
      backgroundImagePath: read<String>('backgroundImagePath'),
      largeAvatar: read<bool>('largeAvatar') ?? false,
      iosPoster: read<bool>('iosPoster') ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CallScreenConfig &&
      other.styleMode == styleMode &&
      other.caption == caption &&
      other.showCaption == showCaption &&
      other.showNumber == showNumber &&
      other.number == number &&
      other.showAvatar == showAvatar &&
      other.showSecondaryActions == showSecondaryActions &&
      other.answerMode == answerMode &&
      other.gradientDirection == gradientDirection &&
      other.animatedBackground == animatedBackground &&
      other.backgroundImagePath == backgroundImagePath &&
      other.largeAvatar == largeAvatar &&
      other.iosPoster == iosPoster &&
      _sameColors(other.customColors, customColors);

  @override
  int get hashCode => Object.hashAll([
    styleMode,
    caption,
    showCaption,
    showNumber,
    number,
    showAvatar,
    showSecondaryActions,
    answerMode,
    gradientDirection,
    animatedBackground,
    backgroundImagePath,
    largeAvatar,
    iosPoster,
    customColors == null ? null : Object.hashAll(customColors!),
  ]);

  static bool _sameColors(List<Color>? a, List<Color>? b) {
    if (a == null || b == null) return a == b;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// 배경을 직접 만들 때 고를 수 있는 색. 통화 화면 글자가 흰색이라 너무 밝은
/// 색은 빼고, 실제 배경화면에서 흔한 톤 위주로 골랐다.
const kCustomBackgroundColors = <Color>[
  Color(0xFF1C1C1E),
  Color(0xFF3A3A3C),
  Color(0xFF5B6B7A),
  Color(0xFF17204A),
  Color(0xFF2F4F8F),
  Color(0xFF3E8EC4),
  Color(0xFF1F5E5B),
  Color(0xFF3F7D58),
  Color(0xFF7A8C3A),
  Color(0xFFB8863B),
  Color(0xFFC2603F),
  Color(0xFFA8323E),
  Color(0xFFB0507F),
  Color(0xFF7B4FA6),
  Color(0xFF45388C),
  Color(0xFF2B1B3D),
];
