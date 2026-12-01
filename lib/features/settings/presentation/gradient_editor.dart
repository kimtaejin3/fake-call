import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/call_screen_config.dart';
import '../../../core/theme/call_theme.dart';
import 'color_picker_sheet.dart';

/// 통화 화면 배경 그라데이션 편집기.
///
/// 색 2~4개를 흐르는 순서대로 늘어놓는다. 색 동그라미를 누르면 색 선택기가
/// 열려 스펙트럼·색상 막대·HEX 로 그 색을 직접 고른다.
class GradientEditor extends StatelessWidget {
  const GradientEditor({
    super.key,
    required this.colors,
    required this.direction,
    required this.onChanged,
  });

  final List<Color> colors;
  final GradientDirection direction;
  final ValueChanged<List<Color>> onChanged;

  Future<void> _pick(BuildContext context, int index) async {
    final picked = await showColorPickerSheet(
      context,
      initial: colors[index],
      title: '${index + 1}번째 색',
    );
    if (picked == null) return;
    onChanged([...colors]..[index] = picked);
  }

  void _add() {
    // 마지막 색을 조금 어둡게 한 색을 붙인다. 바로 눌러 바꾸면 된다.
    final last = HSVColor.fromColor(colors.last);
    final added = last.withValue((last.value * 0.7).clamp(0.0, 1.0)).toColor();
    onChanged([...colors, added]);
  }

  void _remove(int index) => onChanged([...colors]..removeAt(index));

  @override
  Widget build(BuildContext context) {
    final canAdd = colors.length < CallScreenConfig.maxGradientColors;
    final canRemove = colors.length > CallScreenConfig.minGradientColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 지금 만든 그라데이션을 실제 방향으로 보여준다.
        Container(
          height: 56,
          decoration: BoxDecoration(
            gradient: direction.gradientOf(colors),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (var i = 0; i < colors.length; i++)
              _StopButton(
                key: ValueKey('gradient-stop-$i'),
                index: i,
                color: colors[i],
                onTap: () => _pick(context, i),
                onRemove: canRemove ? () => _remove(i) : null,
              ),
            if (canAdd)
              _AddButton(key: const ValueKey('gradient-add'), onTap: _add),
          ],
        ),
      ],
    );
  }
}

/// 그라데이션의 색 하나. 누르면 색 선택기, 오른쪽 위 x 로 빼기.
class _StopButton extends StatelessWidget {
  const _StopButton({
    super.key,
    required this.index,
    required this.color,
    required this.onTap,
    required this.onRemove,
  });

  final int index;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final light = color.computeLuminance() > 0.5;
    return SizedBox(
      width: 60,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Semantics(
                button: true,
                label: '${index + 1}번째 색 바꾸기',
                child: GestureDetector(
                  onTap: onTap,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.surfaceBorder,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.colorize,
                      size: 20,
                      color: light ? Colors.black54 : Colors.white70,
                    ),
                  ),
                ),
              ),
              if (onRemove != null)
                Positioned(
                  right: -4,
                  top: -4,
                  child: GestureDetector(
                    key: ValueKey('gradient-remove-$index'),
                    onTap: onRemove,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.surfaceBorder),
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            hexOf(color),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 60,
      child: Column(
        children: [
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accent.withValues(alpha: 0.10),
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.4),
                ),
              ),
              child: const Icon(Icons.add, color: AppColors.accent),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '색 추가',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
          ),
        ],
      ),
    );
  }
}
