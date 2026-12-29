import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/voice_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/router/routes.dart';
import '../application/settings_provider.dart';
import 'settings_banner.dart';

/// 설정 탭.
class SettingsTab extends ConsumerWidget {
  const SettingsTab({super.key, this.selected = false});

  final bool selected;

  /// 벨소리 모드 선택 시트. 홈의 지연 선택 시트와 같은 형태를 쓴다.
  void _showRingtoneSheet(BuildContext context, WidgetRef ref) {
    final current = ref.read(ringtoneModeProvider);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '전화가 오면',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                for (final mode in RingtoneMode.values)
                  ListTile(
                    onTap: () {
                      ref.read(ringtoneModeProvider.notifier).select(mode);
                      Navigator.of(sheetContext).pop();
                    },
                    title: Text(
                      mode.label,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: mode == current
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    trailing: mode == current
                        ? const Icon(Icons.check, color: AppColors.accent)
                        : null,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ringtoneMode = ref.watch(ringtoneModeProvider);
    final style = ref.watch(
      callScreenConfigProvider.select((c) => c.styleMode),
    );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(top: 20, bottom: 24),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Text(
              '설정',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _SettingsGroup(
            children: [
              _SettingsTile(
                icon: ringtoneMode.playsSound
                    ? Icons.music_note_outlined
                    : ringtoneMode.vibrates
                    ? Icons.vibration
                    : Icons.notifications_off_outlined,
                title: '벨소리',
                trailingLabel: ringtoneMode.label,
                onTap: () => _showRingtoneSheet(context, ref),
              ),
              _SettingsTile(
                icon: Icons.palette_outlined,
                title: '통화 화면 꾸미기',
                trailingLabel: style.label,
                onTap: () => context.push(Routes.callScreenEditor),
                showDivider: kAiVoiceEnabled,
              ),
              // 아직 내보내지 않은 기능은 아예 보여주지 않는다. "출시 예정"
              // 표시는 App Store 심사에서 미완성 기능으로 거절될 수 있다.
              if (kAiVoiceEnabled)
                const _SettingsTile(
                  icon: Icons.record_voice_over_outlined,
                  title: 'AI 음성',
                  trailingLabel: '켜짐',
                  onTap: null,
                  showDivider: false,
                ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            children: [
              _SettingsTile(
                icon: Icons.info_outline,
                title: '앱 정보',
                trailingLabel: '버전 1.0.1',
                onTap: null,
                showDivider: false,
              ),
            ],
          ),
          if (selected) const SettingsBanner(),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailingLabel,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;

  /// 오른쪽에 붙는 현재 값.
  final String? trailingLabel;

  final VoidCallback? onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Icon(icon, color: AppColors.textSecondary, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (trailingLabel != null)
                    Text(
                      trailingLabel!,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  if (onTap != null) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.chevron_right,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          const Divider(height: 1, color: AppColors.surfaceBorder),
      ],
    );
  }
}
