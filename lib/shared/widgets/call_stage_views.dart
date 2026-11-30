import 'package:flutter/material.dart';

import '../../core/theme/call_screen_config.dart';
import '../../core/theme/call_theme.dart';
import 'call_buttons.dart';
import 'caller_avatar.dart';
import 'dial_pad.dart';
import 'galaxy_call_views.dart';
import 'ios_call_header.dart';
import 'swipe_answer.dart';

// 수신/통화 화면의 "그림" 부분.
//
// 실제 화면(IncomingCallScreen/ActiveCallScreen)은 타이머·벨소리·음성 같은
// 상태를 들고 있고, 그리는 일은 이 파일의 위젯에 맡긴다. 통화 화면 꾸미기의
// 미리보기도 같은 위젯을 쓰므로, 미리보기와 실제 화면이 어긋날 일이 없다.

/// 수신(벨 울리는) 화면.
class IncomingCallView extends StatelessWidget {
  const IncomingCallView({
    super.key,
    required this.style,
    required this.config,
    required this.name,
    required this.number,
    required this.onAccept,
    required this.onReject,
  });

  final CallStyle style;
  final CallScreenConfig config;
  final String name;

  /// 발신자에 딸린 번호. [CallScreenConfig.number] 가 있으면 그게 우선한다.
  final String number;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final palette = CallPalette.forStyle(style);
    switch (style) {
      case CallStyle.ios:
        return _IosPosterLayer(
          config: config,
          name: name,
          child: _IosRinging(
            config: config,
            palette: palette,
            name: name,
            number: config.numberOr(number),
            onAccept: onAccept,
            onReject: onReject,
          ),
        );
      case CallStyle.galaxy:
        return GalaxyIncomingView(
          config: config,
          name: name,
          number: config.numberOr(number),
          onAccept: onAccept,
          onReject: onReject,
        );
      case CallStyle.android:
        break;
    }
    return _AndroidRinging(
      config: config,
      palette: palette,
      name: name,
      number: config.numberOr(number),
      onAccept: onAccept,
      onReject: onReject,
    );
  }
}

/// 아이폰 연락처 포스터 흉내 — 사진 대신 이름 첫 글자를 화면 가운데 아주
/// 크게 깐다. 포스터를 끄면 그냥 [child].
class _IosPosterLayer extends StatelessWidget {
  const _IosPosterLayer({
    required this.config,
    required this.name,
    required this.child,
    this.hidden = false,
  });

  final CallScreenConfig config;
  final String name;
  final Widget child;

  /// 키패드처럼 화면을 덮는 게 올라올 때 잠시 숨긴다.
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    if (!config.iosPoster || hidden) return child;
    final trimmed = name.trim();
    final initial = trimmed.isEmpty
        ? ''
        : String.fromCharCode(trimmed.runes.first);
    return Stack(
      children: [
        Align(
          alignment: const Alignment(0, -0.22),
          child: IgnorePointer(
            child: Text(
              initial,
              style: const TextStyle(
                color: Color(0xEBFFFFFF),
                fontSize: 230,
                fontWeight: FontWeight.w600,
                height: 1,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// iOS 수신 화면 — 위쪽에 회선 라벨과 이름, 아래에 메시지 보내기·음성
/// 사서함 보조 액션과 거절·응답 버튼. 꾸미기에서 아바타·번호를 켜면 이름
/// 위·아래에 더한다.
class _IosRinging extends StatelessWidget {
  const _IosRinging({
    required this.config,
    required this.palette,
    required this.name,
    required this.number,
    required this.onAccept,
    required this.onReject,
  });

  final CallScreenConfig config;
  final CallPalette palette;
  final String name;
  final String number;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    const style = CallStyle.ios;
    return Column(
      children: [
        _IosTop(
          config: config,
          palette: palette,
          caption: config.showCaption ? config.captionFor(style) : '',
          name: name,
          number: number,
        ),
        const Spacer(),
        if (config.answerMode == AnswerMode.swipe)
          ..._lockedBottom()
        else
          ..._unlockedBottom(),
        const SizedBox(height: 38),
      ],
    );
  }

  /// 잠금이 풀린 아이폰: 메시지 보내기·음성 사서함 + 거절·응답.
  List<Widget> _unlockedBottom() {
    return [
      if (config.showSecondaryActions) ...[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _IosSecondaryAction(
                icon: Icons.chat_bubble,
                label: '메시지 보내기',
                palette: palette,
              ),
              _IosSecondaryAction(
                icon: Icons.voicemail,
                label: '음성 사서함',
                palette: palette,
              ),
            ],
          ),
        ),
        const SizedBox(height: 38),
      ],
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            CallActionButton(
              icon: Icons.call_end,
              color: palette.decline,
              borderColor: const Color(0x80FF9A94),
              label: '거절',
              labelColor: palette.textPrimary,
              labelFontSize: 17,
              size: palette.actionButtonSize,
              onTap: onReject,
            ),
            CallActionButton(
              icon: Icons.call,
              color: palette.accept,
              borderColor: const Color(0x9988E08A),
              label: '응답',
              labelColor: palette.textPrimary,
              labelFontSize: 17,
              size: palette.actionButtonSize,
              onTap: onAccept,
            ),
          ],
        ),
      ),
    ];
  }

  /// 잠긴 아이폰: 나중에 알림·메시지 + "밀어서 응답하기" 슬라이더.
  List<Widget> _lockedBottom() {
    return [
      if (config.showSecondaryActions) ...[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _IosSecondaryAction(
                icon: Icons.alarm,
                label: '알림',
                palette: palette,
              ),
              _IosSecondaryAction(
                icon: Icons.chat_bubble,
                label: '메시지',
                palette: palette,
              ),
            ],
          ),
        ),
        const SizedBox(height: 34),
      ],
      IosSlideToAnswer(palette: palette, onAccept: onAccept),
      const SizedBox(height: 8),
    ];
  }
}

/// iOS 수신/통화 화면 공통 윗부분: (아바타) + 캡션 + 이름 + (번호).
///
/// 두 화면이 같은 위젯을 써야 응답을 눌렀을 때 글자가 움직이지 않고
/// 캡션만 통화시간으로 바뀐다.
class _IosTop extends StatelessWidget {
  const _IosTop({
    required this.config,
    required this.palette,
    required this.caption,
    required this.name,
    required this.number,
  });

  final CallScreenConfig config;
  final CallPalette palette;
  final String caption;
  final String name;
  final String number;

  @override
  Widget build(BuildContext context) {
    const style = CallStyle.ios;
    final showNumber = config.showNumberFor(style) && number.isNotEmpty;
    if (config.iosPoster) {
      // 포스터는 이름이 주인공이다. 캡션은 작게 위에, 이름은 아주 크게.
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
        child: Column(
          children: [
            Text(
              caption,
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 17,
                fontWeight: FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 50,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
            if (showNumber)
              Text(
                number,
                style: TextStyle(color: palette.textSecondary, fontSize: 17),
              ),
          ],
        ),
      );
    }
    final showAvatar = config.showAvatarFor(style);
    return Column(
      children: [
        SizedBox(height: showAvatar ? 36 : 60),
        if (showAvatar) ...[
          CallerAvatar(
            name: name,
            size: config.largeAvatar ? 128 : 88,
            variant: CallerAvatarVariant.call,
          ),
          const SizedBox(height: 16),
        ],
        IosCallHeader(caption: caption, name: name, palette: palette),
        if (showNumber) ...[
          const SizedBox(height: 4),
          Text(
            number,
            style: TextStyle(color: palette.textSecondary, fontSize: 17),
          ),
        ],
      ],
    );
  }
}

/// iOS 수신 화면의 작은 보조 액션(메시지 보내기/음성 사서함). 실제 전화
/// UI 에도 있는 버튼이라 연출상 필요하지만, 가짜 통화에서는 동작이 없다.
///
/// 라벨이 버튼보다 넓으므로 라벨 폭을 고정해, 아래 큰 버튼과 원의 중심이
/// 세로로 맞도록 한다.
class _IosSecondaryAction extends StatelessWidget {
  const _IosSecondaryAction({
    required this.icon,
    required this.label,
    required this.palette,
  });

  final IconData icon;
  final String label;
  final CallPalette palette;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: Material(
              color: palette.controlIdle,
              shape: CircleBorder(
                side: BorderSide(color: palette.controlBorder, width: 1),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {},
                child: Icon(icon, color: Colors.white, size: 20),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            style: TextStyle(color: palette.textPrimary, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

/// Android(구글 다이얼러) 수신 화면 — 상단 "수신 전화" 라벨, 아바타, 이름,
/// 번호, 하단 거절/응답.
class _AndroidRinging extends StatelessWidget {
  const _AndroidRinging({
    required this.config,
    required this.palette,
    required this.name,
    required this.number,
    required this.onAccept,
    required this.onReject,
  });

  final CallScreenConfig config;
  final CallPalette palette;
  final String name;
  final String number;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    const style = CallStyle.android;
    final showNumber = config.showNumberFor(style) && number.isNotEmpty;

    return Column(
      children: [
        const SizedBox(height: 28),
        Text(
          config.showCaption ? config.captionFor(style) : '',
          style: TextStyle(
            color: palette.textSecondary,
            fontSize: 15,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.4,
          ),
        ),
        const Spacer(flex: 2),
        if (config.showAvatarFor(style)) ...[
          CallerAvatar(
            name: name,
            size: config.largeAvatar ? 150 : 112,
            variant: CallerAvatarVariant.call,
          ),
          const SizedBox(height: 24),
        ],
        Text(
          name,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 32,
            fontWeight: FontWeight.w400,
          ),
        ),
        if (showNumber) ...[
          const SizedBox(height: 8),
          Text(
            number,
            style: TextStyle(color: palette.textSecondary, fontSize: 16),
          ),
        ],
        const Spacer(flex: 4),
        if (config.showSecondaryActions)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.chat_bubble_outline,
                color: palette.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                '메시지 보내기',
                style: TextStyle(color: palette.textSecondary, fontSize: 15),
              ),
            ],
          ),
        const SizedBox(height: 40),
        if (config.answerMode == AnswerMode.swipe)
          AndroidSwipeToAnswer(
            palette: palette,
            onAccept: onAccept,
            onReject: onReject,
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 44),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CallActionButton(
                  icon: Icons.call_end,
                  color: palette.decline,
                  label: '거절',
                  labelColor: palette.textSecondary,
                  size: palette.actionButtonSize,
                  onTap: onReject,
                ),
                CallActionButton(
                  icon: Icons.call,
                  color: palette.accept,
                  label: '응답',
                  labelColor: palette.textSecondary,
                  size: palette.actionButtonSize,
                  onTap: onAccept,
                ),
              ],
            ),
          ),
        const SizedBox(height: 40),
      ],
    );
  }
}

/// 통화 중 화면.
///
/// AI 대사 자막과 음성 파형은 일부러 그리지 않는다. 실제 통화 화면에는 없는
/// 요소라 옆 사람에게 즉시 앱임을 알려버리기 때문이다.
class ActiveCallView extends StatelessWidget {
  const ActiveCallView({
    super.key,
    required this.style,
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

  final CallStyle style;
  final CallScreenConfig config;
  final String name;
  final String number;

  /// "00:12" 형식의 통화시간.
  final String duration;
  final bool micMuted;
  final bool speakerOn;
  final bool showKeypad;
  final VoidCallback onToggleMic;
  final VoidCallback onToggleSpeaker;
  final VoidCallback onShowKeypad;
  final VoidCallback onHideKeypad;

  /// null 이면 이미 끊는 중.
  final VoidCallback? onEnd;

  @override
  Widget build(BuildContext context) {
    final palette = CallPalette.forStyle(style);
    switch (style) {
      case CallStyle.ios:
        return _IosPosterLayer(
          config: config,
          name: name,
          hidden: showKeypad,
          child: _buildIos(palette),
        );
      case CallStyle.android:
        return _buildAndroid(palette);
      case CallStyle.galaxy:
        return GalaxyActiveView(
          config: config,
          name: name,
          number: config.numberOr(number),
          duration: duration,
          micMuted: micMuted,
          speakerOn: speakerOn,
          showKeypad: showKeypad,
          onToggleMic: onToggleMic,
          onToggleSpeaker: onToggleSpeaker,
          onShowKeypad: onShowKeypad,
          onHideKeypad: onHideKeypad,
          onEnd: onEnd,
        );
    }
  }

  /// iOS — 위쪽에 통화시간과 이름, 아래에 종료 버튼이 섞인 3x2 그리드.
  /// 수신 화면과 머리글 자리가 같아서 응답을 누르면 캡션이 통화시간으로만
  /// 바뀐다.
  Widget _buildIos(CallPalette palette) {
    return Column(
      children: [
        _IosTop(
          config: config,
          palette: palette,
          caption: duration,
          name: name,
          number: config.numberOr(number),
        ),
        const Spacer(),
        if (showKeypad) ...[
          DialPad(palette: palette, onHide: onHideKeypad),
          const SizedBox(height: 12),
          _EndCallButton(palette: palette, isIos: true, onTap: onEnd),
        ] else
          _IosControlGrid(
            palette: palette,
            micMuted: micMuted,
            speakerOn: speakerOn,
            onToggleMic: onToggleMic,
            onToggleSpeaker: onToggleSpeaker,
            onShowKeypad: onShowKeypad,
            onEnd: onEnd,
          ),
        const SizedBox(height: 38),
      ],
    );
  }

  Widget _buildAndroid(CallPalette palette) {
    const style = CallStyle.android;
    final shownNumber = config.numberOr(number);
    return Column(
      children: [
        const SizedBox(height: 24),
        // 키패드가 올라오면 실제 전화 앱처럼 상단이 접힌다.
        if (!showKeypad && config.showAvatarFor(style)) ...[
          CallerAvatar(
            name: name,
            size: config.largeAvatar ? 140 : 100,
            variant: CallerAvatarVariant.call,
          ),
          const SizedBox(height: 20),
        ],
        Text(
          name,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 28,
            fontWeight: FontWeight.w400,
          ),
        ),
        if (!showKeypad &&
            config.showNumberFor(style) &&
            shownNumber.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            shownNumber,
            style: TextStyle(color: palette.textSecondary, fontSize: 15),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          '통화 중  $duration',
          style: TextStyle(
            color: palette.textSecondary,
            fontSize: 17,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const Spacer(),
        if (showKeypad)
          DialPad(palette: palette, onHide: onHideKeypad)
        else
          _AndroidControlGrid(
            palette: palette,
            micMuted: micMuted,
            speakerOn: speakerOn,
            onToggleMic: onToggleMic,
            onToggleSpeaker: onToggleSpeaker,
            onShowKeypad: onShowKeypad,
          ),
        const Spacer(),
        _EndCallButton(palette: palette, isIos: false, onTap: onEnd),
        const SizedBox(height: 32),
      ],
    );
  }
}

/// iOS 통화 중 3x2 그리드 — 스피커/소리 끔/키패드, 통화 추가/종료/더 보기.
///
/// 스피커·소리 끔·키패드만 실제로 동작하고, 통화 추가·더 보기는 눌리는
/// 느낌만 남긴다. 영상 통화(FaceTime) 버튼은 두지 않는다 — Apple 상표라
/// App Store 심사(가이드라인 5.2.5)에서 문제 될 수 있고, 가짜 통화에서는
/// 눌러도 아무 일이 없어 오히려 어색하다.
class _IosControlGrid extends StatelessWidget {
  const _IosControlGrid({
    required this.palette,
    required this.micMuted,
    required this.speakerOn,
    required this.onToggleMic,
    required this.onToggleSpeaker,
    required this.onShowKeypad,
    required this.onEnd,
  });

  final CallPalette palette;
  final bool micMuted;
  final bool speakerOn;
  final VoidCallback onToggleMic;
  final VoidCallback onToggleSpeaker;
  final VoidCallback onShowKeypad;
  final VoidCallback? onEnd;

  static const double _labelSize = 17;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _row([
            CallControlButton(
              icon: Icons.volume_up,
              label: '스피커',
              palette: palette,
              active: speakerOn,
              labelFontSize: _labelSize,
              onTap: onToggleSpeaker,
            ),
            CallControlButton(
              icon: Icons.mic_off,
              label: '소리 끔',
              palette: palette,
              active: micMuted,
              labelFontSize: _labelSize,
              onTap: onToggleMic,
            ),
            CallControlButton(
              icon: Icons.dialpad,
              label: '키패드',
              palette: palette,
              labelFontSize: _labelSize,
              onTap: onShowKeypad,
            ),
          ]),
          const SizedBox(height: 18),
          _row([
            CallControlButton(
              icon: Icons.person_add_alt_1,
              label: '통화 추가',
              palette: palette,
              labelFontSize: _labelSize,
              onTap: () {},
            ),
            CallActionButton(
              icon: Icons.call_end,
              color: palette.decline,
              borderColor: const Color(0x80FF9A94),
              label: '종료',
              labelColor: palette.textPrimary,
              labelFontSize: _labelSize,
              size: palette.controlButtonSize,
              onTap: onEnd ?? () {},
            ),
            CallControlButton(
              icon: Icons.more_horiz,
              label: '더 보기',
              palette: palette,
              labelFontSize: _labelSize,
              onTap: () {},
            ),
          ]),
        ],
      ),
    );
  }

  Widget _row(List<Widget> buttons) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: buttons,
    );
  }
}

/// Android 통화 중 컨트롤 3x2 그리드.
///
/// 음소거/스피커/키패드만 실제로 동작한다. 나머지는 실제 전화 화면에 있는
/// 버튼이라 연출상 자리를 지키지만, 가짜 통화에서는 의미가 없어 눌러도
/// 상태가 바뀌지 않는다(잉크 반응만 남긴다).
class _AndroidControlGrid extends StatelessWidget {
  const _AndroidControlGrid({
    required this.palette,
    required this.micMuted,
    required this.speakerOn,
    required this.onToggleMic,
    required this.onToggleSpeaker,
    required this.onShowKeypad,
  });

  final CallPalette palette;
  final bool micMuted;
  final bool speakerOn;
  final VoidCallback onToggleMic;
  final VoidCallback onToggleSpeaker;
  final VoidCallback onShowKeypad;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _row([
          CallControlButton(
            icon: Icons.mic_off,
            label: '음소거',
            palette: palette,
            active: micMuted,
            onTap: onToggleMic,
          ),
          CallControlButton(
            icon: Icons.dialpad,
            label: '키패드',
            palette: palette,
            onTap: onShowKeypad,
          ),
          CallControlButton(
            icon: Icons.volume_up,
            label: '스피커',
            palette: palette,
            active: speakerOn,
            onTap: onToggleSpeaker,
          ),
        ]),
        const SizedBox(height: 26),
        _row([
          CallControlButton(
            icon: Icons.person_add_alt,
            label: '통화 추가',
            palette: palette,
            onTap: () {},
          ),
          CallControlButton(
            icon: Icons.pause,
            label: '보류',
            palette: palette,
            onTap: () {},
          ),
          CallControlButton(
            icon: Icons.videocam,
            label: '영상 통화',
            palette: palette,
            onTap: () {},
          ),
        ]),
      ],
    );
  }

  Widget _row(List<Widget> buttons) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < buttons.length; i++) ...[
          if (i > 0) const SizedBox(width: 30),
          buttons[i],
        ],
      ],
    );
  }
}

/// 통화 종료 버튼. iOS 는 원형, Android(구글 다이얼러)는 알약형.
class _EndCallButton extends StatelessWidget {
  const _EndCallButton({
    required this.palette,
    required this.isIos,
    required this.onTap,
  });

  final CallPalette palette;
  final bool isIos;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (isIos) {
      return SizedBox(
        width: palette.actionButtonSize,
        height: palette.actionButtonSize,
        child: Material(
          color: palette.decline,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: const Icon(Icons.call_end, color: Colors.white, size: 34),
          ),
        ),
      );
    }

    return SizedBox(
      width: 168,
      height: 60,
      child: Material(
        color: palette.decline,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: const Icon(Icons.call_end, color: Colors.white, size: 30),
        ),
      ),
    );
  }
}
