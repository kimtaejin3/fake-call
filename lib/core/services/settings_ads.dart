import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

final settingsAdsProvider = Provider<SettingsAds>((_) => GoogleSettingsAds());

typedef BannerConfig = ({String region, String timeZone, String unit});

/// 기기 설정은 허용 범위를 좁히는 필터다. IP 기반 UMP 확인도 반드시 거친다.
/// 앱은 한국에서만 판매하며, 광고 요청 전 UMP 확인도 반드시 거친다.
bool isBannerCandidate(BannerConfig config) =>
    config.region == 'KR' &&
    config.timeZone == 'Asia/Seoul' &&
    config.unit.isNotEmpty;

abstract interface class SettingsAds {
  Future<BannerConfig> configuration();
  Future<bool> checkConsent();
  Future<void> initialize();
  SettingsBannerAd create({
    required String unit,
    required AdSize size,
    required AdRequest request,
    required VoidCallback onLoaded,
    required VoidCallback onFailure,
  });
}

abstract interface class SettingsBannerAd {
  Future<void> load();
  Widget view();
  Future<void> dispose();
}

class GoogleSettingsAds implements SettingsAds {
  GoogleSettingsAds({ConsentInformation? consent})
    : _consent = consent ?? ConsentInformation.instance;

  static const _channel = MethodChannel('excusecall/settings_ads');
  final ConsentInformation _consent;
  Future<void>? _initialization;

  @override
  Future<BannerConfig> configuration() async {
    final values = await _channel.invokeMapMethod<String, String>(
      'configuration',
    );
    return (
      region: values?['region'] ?? '',
      timeZone: values?['timeZone'] ?? '',
      unit: values?['unit'] ?? '',
    );
  }

  @override
  Future<bool> checkConsent() async {
    final updated = Completer<bool>();
    _consent.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => updated.complete(true),
      (_) => updated.complete(false),
    );
    // 오류 시 이전 세션의 동의 상태를 재사용하지 않는다. 폼도 열지 않는다.
    if (!await updated.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () => false,
    )) {
      return false;
    }
    return await _consent.getConsentStatus() == ConsentStatus.notRequired &&
        await _consent.getPrivacyOptionsRequirementStatus() ==
            PrivacyOptionsRequirementStatus.notRequired &&
        await _consent.canRequestAds();
  }

  @override
  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    try {
      await _channel.invokeMethod<void>('prepare');
      final sdk = MobileAds.instance;
      // iOS 플러그인은 이 호출을 setPublisherFirstPartyIDEnabled로 전달한다.
      await sdk.setSameAppKeyEnabled(false);
      await sdk.setAppMuted(true);
      await sdk.disableMediationInitialization();
      await sdk.initialize();
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  @override
  SettingsBannerAd create({
    required String unit,
    required AdSize size,
    required AdRequest request,
    required VoidCallback onLoaded,
    required VoidCallback onFailure,
  }) => _GoogleBanner(
    BannerAd(
      adUnitId: unit,
      size: size,
      request: request,
      listener: BannerAdListener(
        onAdLoaded: (_) => onLoaded(),
        onAdFailedToLoad: (_, _) => onFailure(),
      ),
    ),
  );
}

class _GoogleBanner implements SettingsBannerAd {
  _GoogleBanner(this._ad);
  final BannerAd _ad;

  @override
  Future<void> load() => _ad.load();
  @override
  Widget view() => AdWidget(ad: _ad);
  @override
  Future<void> dispose() => _ad.dispose();
}
