import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/call_screen_config.dart';
import '../../../core/theme/call_theme.dart';
import '../../../shared/models/caller.dart';
import '../../../shared/widgets/call_stage_views.dart';
import '../application/settings_provider.dart';

/// 미리보기에 쓸 발신자. 실제 전화에 쓰는 이름과 상관없이 늘 같은 모습이라
/// 비교하기 쉽다.
const _previewName = '엄마';

/// 상단 문구로 자주 쓰는 라벨. 아이폰은 이름 위에 회선 종류를, 안드로이드는
/// 맨 위에 통화 상태를 적는 자리라 고를 만한 말이 다르다.
List<String> _captionPresetsFor(CallStyle style) => style == CallStyle.ios
    ? const ['휴대전화', '집', '직장', '기타']
    : const ['수신 전화', '휴대전화', '집', '직장'];

String _secondaryDescriptionFor(CallStyle style, AnswerMode mode) {
  if (style == CallStyle.android) return '수신 화면의 메시지 보내기';
  return mode == AnswerMode.swipe
      ? '슬라이더 위의 알림·메시지'
      : '수신 화면의 메시지 보내기·음성 사서함';
}

/// 통화 화면 꾸미기.
///
/// 위에 실제 수신/통화 화면을 축소한 미리보기를 두고, 아래에서 바꾸는 즉시
/// 반영한다. 미리보기는 실제 화면과 같은 위젯([IncomingCallView] 등)을 그린다.
class CallScreenEditor extends ConsumerStatefulWidget {
  const CallScreenEditor({super.key});

  @override
  ConsumerState<CallScreenEditor> createState() => _CallScreenEditorState();
}

class _CallScreenEditorState extends ConsumerState<CallScreenEditor> {
  bool _previewActive = false;
  late final TextEditingController _captionController;
  late final TextEditingController _numberController;

  @override
  void initState() {
    super.initState();
    final config = ref.read(callScreenConfigProvider);
    _captionController = TextEditingController(text: config.caption ?? '');
    _numberController = TextEditingController(text: config.number);
  }

  @override
  void dispose() {
    _captionController.dispose();
    _numberController.dispose();
    super.dispose();
  }

  void _update(CallScreenConfig Function(CallScreenConfig) change) {
    ref.read(callScreenConfigProvider.notifier).update(change);
  }

  void _reset() {
    ref.read(callScreenConfigProvider.notifier).reset();
    _captionController.clear();
    _numberController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(callScreenConfigProvider);
    final style = resolveCallStyle(context, config.styleMode);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text(
          '통화 화면 꾸미기',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: _reset,
            child: const Text('처음대로'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _PreviewToggle(
            active: _previewActive,
            onChanged: (v) => setState(() => _previewActive = v),
          ),
          const SizedBox(height: 12),
          Center(
            child: _PhonePreview(
              style: style,
              config: config,
              active: _previewActive,
            ),
          ),
          const SizedBox(height: 24),
          const _SectionTitle('모양'),
          Row(
            children: [
              for (final mode in CallStyleMode.values) ...[
                if (mode != CallStyleMode.values.first)
                  const SizedBox(width: 10),
                Expanded(
                  child: _StyleCard(
                    mode: mode,
                    style: resolveCallStyle(context, mode),
                    config: config,
                    selected: config.styleMode == mode,
                    onTap: () => _update((c) => c.copyWith(styleMode: mode)),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          const _SectionTitle('전화 받는 방식'),
          _Card(
            child: Column(
              children: [
                for (final mode in AnswerMode.values) ...[
                  if (mode != AnswerMode.values.first)
                    const Divider(height: 1, color: AppColors.surfaceBorder),
                  _RadioRow(
                    title: mode.labelFor(style),
                    subtitle: mode.descriptionFor(style),
                    selected: config.answerMode == mode,
                    onTap: () {
                      _update((c) => c.copyWith(answerMode: mode));
                      setState(() => _previewActive = false);
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _SectionTitle('배경'),
          _BackgroundSection(config: config),
          const SizedBox(height: 20),
          const _SectionTitle('화면 요소'),
          _Card(
            child: Column(
              children: [
                _SwitchRow(
                  title: '상단 문구',
                  subtitle: style == CallStyle.ios
                      ? '이름 위의 "휴대전화" 같은 글자'
                      : '맨 위의 "수신 전화" 같은 글자',
                  value: config.showCaption,
                  onChanged: (v) => _update((c) => c.copyWith(showCaption: v)),
                ),
                if (config.showCaption)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _captionController,
                          maxLength: 20,
                          decoration: InputDecoration(
                            isDense: true,
                            counterText: '',
                            hintText: CallScreenConfig.defaultCaptionFor(style),
                          ),
                          onChanged: (text) => _update(
                            (c) => c.copyWith(
                              caption: () => text.trim().isEmpty ? null : text,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final preset in _captionPresetsFor(style))
                              ActionChip(
                                label: Text(preset),
                                onPressed: () {
                                  _captionController.text = preset;
                                  _update(
                                    (c) => c.copyWith(caption: () => preset),
                                  );
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 1, color: AppColors.surfaceBorder),
                _SwitchRow(
                  title: '전화번호',
                  subtitle: '이름 아래에 번호 표시',
                  value: config.showNumberFor(style),
                  onChanged: (v) =>
                      _update((c) => c.copyWith(showNumber: () => v)),
                ),
                if (config.showNumberFor(style))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: TextField(
                      controller: _numberController,
                      keyboardType: TextInputType.phone,
                      maxLength: 20,
                      decoration: const InputDecoration(
                        isDense: true,
                        counterText: '',
                        hintText: '비워두면 이름에 맞춰 자동으로 만들어요',
                      ),
                      onChanged: (text) =>
                          _update((c) => c.copyWith(number: text)),
                    ),
                  ),
                const Divider(height: 1, color: AppColors.surfaceBorder),
                _SwitchRow(
                  title: '프로필 원',
                  subtitle: '이름 첫 글자가 들어간 동그라미',
                  value: config.showAvatarFor(style),
                  onChanged: (v) =>
                      _update((c) => c.copyWith(showAvatar: () => v)),
                ),
                const Divider(height: 1, color: AppColors.surfaceBorder),
                _SwitchRow(
                  title: '보조 버튼',
                  subtitle: _secondaryDescriptionFor(style, config.answerMode),
                  value: config.showSecondaryActions,
                  onChanged: (v) =>
                      _update((c) => c.copyWith(showSecondaryActions: v)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewToggle extends StatelessWidget {
  const _PreviewToggle({required this.active, required this.onChanged});

  final bool active;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: false, label: Text('전화 올 때')),
          ButtonSegment(value: true, label: Text('통화 중')),
        ],
        selected: {active},
        onSelectionChanged: (s) => onChanged(s.first),
      ),
    );
  }
}

/// 실제 폰 크기(393×852)로 그린 화면을 줄여 보여준다. 줄이기 전 크기로
/// 그려야 글자·버튼 비율이 실제와 같다.
class _PhonePreview extends StatelessWidget {
  const _PhonePreview({
    required this.style,
    required this.config,
    required this.active,
    this.height = 380,
    this.bezel = 5,
  });

  final CallStyle style;
  final CallScreenConfig config;
  final bool active;
  final double height;
  final double bezel;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(height * 0.074),
        border: Border.all(color: const Color(0xFF1C1C1E), width: bezel),
      ),
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: _PhoneScreen.size.width / _PhoneScreen.size.height,
        child: IgnorePointer(
          child: FittedBox(
            child: SizedBox.fromSize(
              size: _PhoneScreen.size,
              child: _PhoneScreen(style: style, config: config, active: active),
            ),
          ),
        ),
      ),
    );
  }
}

/// 실제 폰 크기(393×852)로 그린 통화 화면. 줄이기 전 크기로 그려야
/// 글자·버튼 비율이 실제와 같다.
class _PhoneScreen extends ConsumerWidget {
  const _PhoneScreen({
    required this.style,
    required this.config,
    required this.active,
  });

  final CallStyle style;
  final CallScreenConfig config;
  final bool active;

  static const size = Size(393, 852);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(callBackgroundColorsProvider);
    final number = Caller.custom(_previewName).phoneNumber;

    final screen = active
        ? ActiveCallView(
            style: style,
            config: config,
            name: _previewName,
            number: number,
            duration: '00:12',
            micMuted: false,
            speakerOn: false,
            showKeypad: false,
            onToggleMic: () {},
            onToggleSpeaker: () {},
            onShowKeypad: () {},
            onHideKeypad: () {},
            onEnd: () {},
          )
        : IncomingCallView(
            style: style,
            config: config,
            name: _previewName,
            number: number,
            onAccept: () {},
            onReject: () {},
          );

    return CallBackgroundView(
      colors: colors,
      // 상태바·홈 인디케이터 자리.
      child: Padding(
        padding: const EdgeInsets.only(top: 54, bottom: 34),
        child: screen,
      ),
    );
  }
}

/// 모양 고르기 카드 — 그 모양으로 그린 작은 수신 화면과 이름.
class _StyleCard extends StatelessWidget {
  const _StyleCard({
    required this.mode,
    required this.style,
    required this.config,
    required this.selected,
    required this.onTap,
  });

  final CallStyleMode mode;
  final CallStyle style;
  final CallScreenConfig config;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.surfaceBorder,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              _PhonePreview(
                style: style,
                config: config.copyWith(styleMode: mode),
                active: false,
                height: 120,
                bezel: 2.5,
              ),
              const SizedBox(height: 8),
              Text(
                mode.label,
                maxLines: 1,
                style: TextStyle(
                  color: selected ? AppColors.accent : AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RadioRow extends StatelessWidget {
  const _RadioRow({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      title: Text(
        title,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 15,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
      trailing: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_off,
        color: selected ? AppColors.accent : AppColors.surfaceBorder,
      ),
    );
  }
}

/// 프리셋 견본 + 직접 만들기(위 색 / 아래 색).
class _BackgroundSection extends ConsumerWidget {
  const _BackgroundSection({required this.config});

  final CallScreenConfig config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preset = ref.watch(callBackgroundProvider);
    final custom = config.customColors;
    final notifier = ref.read(callScreenConfigProvider.notifier);

    void setCustom({Color? top, Color? bottom}) {
      final current = custom ?? [preset.colors.first, preset.colors.last];
      notifier.update(
        (c) => c.copyWith(
          customColors: () => [top ?? current.first, bottom ?? current.last],
        ),
      );
    }

    return _Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '내 폰 배경화면과 비슷한 색을 고르면 더 진짜 같아요.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 12,
              children: [
                for (final background in CallBackground.values)
                  _Swatch(
                    colors: background.colors,
                    label: background.label,
                    selected: custom == null && background == preset,
                    onTap: () {
                      ref
                          .read(callBackgroundProvider.notifier)
                          .select(background);
                      notifier.update((c) => c.copyWith(customColors: () => null));
                    },
                  ),
                if (custom != null)
                  _Swatch(
                    colors: custom,
                    label: '직접',
                    selected: true,
                    onTap: () {},
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              '직접 만들기',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            _ColorRow(
              label: '위',
              selected: custom?.first,
              onPick: (color) => setCustom(top: color),
            ),
            const SizedBox(height: 8),
            _ColorRow(
              label: '아래',
              selected: custom?.last,
              onPick: (color) => setCustom(bottom: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.colors,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final List<Color> colors;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 78,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? AppColors.accent : AppColors.surfaceBorder,
                width: selected ? 3 : 1,
              ),
            ),
            child: selected
                ? const Icon(Icons.check, color: Colors.white, size: 20)
                : null,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// 한 줄로 가로 스크롤되는 색 점들.
class _ColorRow extends StatelessWidget {
  const _ColorRow({
    required this.label,
    required this.selected,
    required this.onPick,
  });

  final String label;
  final Color? selected;
  final ValueChanged<Color> onPick;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 32,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final color in kCustomBackgroundColors)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => onPick(color),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: color == selected
                                ? AppColors.accent
                                : Colors.white,
                            width: color == selected ? 3 : 1,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
      value: value,
      activeThumbColor: Colors.white,
      activeTrackColor: AppColors.accent,
      inactiveThumbColor: Colors.white,
      inactiveTrackColor: AppColors.surfaceBorder,
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      thumbIcon: const WidgetStatePropertyAll(null),
      onChanged: onChanged,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  /// Container 대신 Material 인 이유: 안의 SwitchListTile 이 눌림 효과를
  /// 가장 가까운 Material 에 그리므로, 색을 가진 Container 가 사이에 끼면
  /// 그 효과가 가려진다.
  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.surfaceBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
