import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../core/services/settings_ads.dart';

bool supportsSettingsAds(TargetPlatform platform, {required bool web}) =>
    !web && platform == TargetPlatform.iOS;

/// 설정 탭이 실제로 보이는 동안만 하나의 배너를 소유한다.
class SettingsBanner extends StatelessWidget {
  const SettingsBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (!supportsSettingsAds(defaultTargetPlatform, web: kIsWeb) ||
        ModalRoute.isCurrentOf(context) != true) {
      return const SizedBox.shrink();
    }
    return LayoutBuilder(
      builder: (_, constraints) {
        if (constraints.maxWidth < AdSize.banner.width) {
          return const SizedBox.shrink();
        }
        return const _BannerSlot();
      },
    );
  }
}

class _BannerSlot extends ConsumerStatefulWidget {
  const _BannerSlot();

  @override
  ConsumerState<_BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends ConsumerState<_BannerSlot>
    with WidgetsBindingObserver {
  SettingsBannerAd? _ad;
  Future<void>? _disposal;
  bool _loaded = false;
  bool _deferred = true;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updateLifecycle(WidgetsBinding.instance.lifecycleState);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      _updateLifecycle(state);

  void _updateLifecycle(AppLifecycleState? state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _deferred = true;
      _clear();
    } else if (_deferred || state == AppLifecycleState.resumed) {
      _deferred = false;
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    _clear();
    final generation = _generation;
    bool current() => mounted && generation == _generation;
    // 해제 중 다시 상태가 바뀌면 가장 최근 요청만 진행한다.
    await _disposal;
    if (!current()) return;
    final ads = ref.read(settingsAdsProvider);
    try {
      final config = await ads.configuration();
      if (!current() || !isBannerCandidate(config)) return;
      if (!await ads.checkConsent() || !current()) return;
      await ads.initialize();
      if (!current()) return;
      final ad = ads.create(
        unit: config.unit,
        size: AdSize.banner,
        request: const AdRequest(nonPersonalizedAds: true),
        onLoaded: () {
          if (current()) setState(() => _loaded = true);
        },
        onFailure: () {
          if (current()) _clear();
        },
      );
      _ad = ad;
      await ad.load();
    } catch (_) {
      if (current()) _clear();
    }
  }

  void _clear() {
    _generation++;
    final ad = _ad;
    _ad = null;
    if (_loaded) setState(() => _loaded = false);
    if (ad != null) _disposal = ad.dispose().catchError((_) {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _loaded = false;
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Center(
        child: SizedBox(
          width: AdSize.banner.width.toDouble(),
          height: AdSize.banner.height.toDouble(),
          child: _ad!.view(),
        ),
      ),
    );
  }
}
