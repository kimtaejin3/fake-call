import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/call_screen_config.dart';
import '../../../core/theme/call_theme.dart';

/// 통화 화면 배경 그라데이션 편집기.
///
/// 색 2~4개를 흐르는 순서대로 늘어놓고, 하나를 골라 색상·채도·밝기를
/// 조절한다. 색 고르기 패키지 없이 HSV 슬라이더로 만든 이유: 자주 바꾸는
/// 화면이 아니라 의존성을 늘릴 만큼은 아니고, 슬라이더 세 개면 어두운
/// 배경화면 톤을 맞추기엔 충분하다.
class GradientEditor extends StatefulWidget {
  const GradientEditor({
    super.key,
    required this.colors,
    required this.direction,
    required this.onChanged,
  });

  final List<Color> colors;
  final GradientDirection direction;
  final ValueChanged<List<Color>> onChanged;

  @override
  State<GradientEditor> createState() => _GradientEditorState();
}

class _GradientEditorState extends State<GradientEditor> {
  int _selected = 0;

  /// 고른 색의 HSV. 색에서 매번 다시 뽑으면 채도가 0 일 때 색상 값이
  /// 사라져 슬라이더가 튀므로 따로 들고 있는다.
  late HSVColor _hsv = HSVColor.fromColor(widget.colors[_selected]);

  @override
  void didUpdateWidget(GradientEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selected >= widget.colors.length) {
      _selected = widget.colors.length - 1;
    }
    // 밖에서 바뀐 경우(프리셋 선택·초기화)에만 다시 읽는다.
    if (widget.colors[_selected] != _hsv.toColor()) {
      _hsv = HSVColor.fromColor(widget.colors[_selected]);
    }
  }

  void _select(int index) {
    setState(() {
      _selected = index;
      _hsv = HSVColor.fromColor(widget.colors[index]);
    });
  }

  void _setHsv(HSVColor hsv) {
    setState(() => _hsv = hsv);
    final next = [...widget.colors];
    next[_selected] = hsv.toColor();
    widget.onChanged(next);
  }

  void _setColor(Color color) => _setHsv(HSVColor.fromColor(color));

  void _add() {
    final colors = widget.colors;
    final at = _selected + 1;
    // 고른 색과 다음 색 사이의 중간 색을 끼운다. 끝이면 고른 색을 조금
    // 어둡게 한 색을 붙인다.
    final added = at < colors.length
        ? Color.lerp(colors[_selected], colors[at], 0.5)!
        : HSVColor.fromColor(colors[_selected])
            .withValue(
              (HSVColor.fromColor(colors[_selected]).value * 0.7)
                  .clamp(0.0, 1.0),
            )
            .toColor();
    final next = [...colors]..insert(at, added);
    widget.onChanged(next);
    setState(() {
      _selected = at;
      _hsv = HSVColor.fromColor(added);
    });
  }

  void _remove() {
    final next = [...widget.colors]..removeAt(_selected);
    final index = _selected.clamp(0, next.length - 1);
    widget.onChanged(next);
    setState(() {
      _selected = index;
      _hsv = HSVColor.fromColor(next[index]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final canAdd = colors.length < CallScreenConfig.maxGradientColors;
    final canRemove = colors.length > CallScreenConfig.minGradientColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 흐르는 순서를 한눈에 보는 띠.
        Container(
          height: 28,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: colors),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < colors.length; i++) ...[
              _StopDot(
                key: ValueKey('gradient-stop-$i'),
                color: colors[i],
                selected: i == _selected,
                onTap: () => _select(i),
              ),
              const SizedBox(width: 10),
            ],
            const Spacer(),
            _RoundIconButton(
              key: const ValueKey('gradient-remove'),
              icon: Icons.remove,
              tooltip: '고른 색 빼기',
              onTap: canRemove ? _remove : null,
            ),
            const SizedBox(width: 8),
            _RoundIconButton(
              key: const ValueKey('gradient-add'),
              icon: Icons.add,
              tooltip: '색 추가',
              onTap: canAdd ? _add : null,
            ),
          ],
        ),
        const SizedBox(height: 14),
        _TrackSlider(
          label: '색상',
          value: _hsv.hue / 360,
          trackColors: [
            for (var h = 0; h <= 360; h += 60)
              HSVColor.fromAHSV(1, h.toDouble(), 1, 1).toColor(),
          ],
          onChanged: (v) => _setHsv(_hsv.withHue(v * 360)),
        ),
        _TrackSlider(
          label: '채도',
          value: _hsv.saturation,
          trackColors: [
            _hsv.withSaturation(0).toColor(),
            _hsv.withSaturation(1).toColor(),
          ],
          onChanged: (v) => _setHsv(_hsv.withSaturation(v)),
        ),
        _TrackSlider(
          label: '밝기',
          value: _hsv.value,
          trackColors: [
            Colors.black,
            _hsv.withValue(1).toColor(),
          ],
          onChanged: (v) => _setHsv(_hsv.withValue(v)),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final color in kCustomBackgroundColors)
              GestureDetector(
                onTap: () => _setColor(color),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surfaceBorder),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _StopDot extends StatelessWidget {
  const _StopDot({
    super.key,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.surfaceBorder,
            width: selected ? 2.5 : 1,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled
            ? AppColors.accent.withValues(alpha: 0.12)
            : AppColors.surfaceBorder.withValues(alpha: 0.5),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(
              icon,
              size: 18,
              color: enabled ? AppColors.accent : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// 트랙 자체가 그라데이션인 슬라이더. 손가락을 댄 자리로 바로 값이 간다.
class _TrackSlider extends StatelessWidget {
  const _TrackSlider({
    required this.label,
    required this.value,
    required this.trackColors,
    required this.onChanged,
  });

  final String label;
  final double value;
  final List<Color> trackColors;
  final ValueChanged<double> onChanged;

  static const double _height = 22;
  static const double _thumb = 26;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final usable = width - _thumb;
                void update(double dx) => onChanged(
                      ((dx - _thumb / 2) / usable).clamp(0.0, 1.0),
                    );
                return Semantics(
                  label: label,
                  slider: true,
                  value: '${(value * 100).round()}%',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) => update(d.localPosition.dx),
                    onHorizontalDragUpdate: (d) => update(d.localPosition.dx),
                    child: SizedBox(
                      height: _thumb + 4,
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          Container(
                            height: _height,
                            margin: const EdgeInsets.symmetric(
                              horizontal: _thumb / 2 - 4,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: trackColors),
                              borderRadius: BorderRadius.circular(_height / 2),
                            ),
                          ),
                          Positioned(
                            left: usable * value.clamp(0.0, 1.0),
                            child: Container(
                              width: _thumb,
                              height: _thumb,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                border: Border.all(
                                  color: const Color(0x33000000),
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x33000000),
                                    blurRadius: 4,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
