import 'dart:async';
import 'dart:io';

import 'package:ai_fake_call/core/router/app_router.dart';
import 'package:ai_fake_call/core/services/settings_ads.dart';
import 'package:ai_fake_call/core/theme/app_theme.dart';
import 'package:ai_fake_call/features/settings/application/settings_provider.dart';
import 'package:ai_fake_call/features/settings/presentation/call_screen_editor.dart';
import 'package:ai_fake_call/features/settings/presentation/settings_banner.dart';
import 'package:ai_fake_call/features/voice_call/presentation/active_call_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

const _key = Key('test-banner');

class _Banner implements SettingsBannerAd {
  _Banner(this.loaded, this.failed);
  final VoidCallback loaded;
  final VoidCallback failed;
  int disposals = 0;
  int loads = 0;

  @override
  Future<void> load() async => loads++;
  @override
  Widget view() => const SizedBox.expand(key: _key);
  @override
  Future<void> dispose() async => disposals++;
}

class _Ads implements SettingsAds {
  BannerConfig config = (region: 'KR', timeZone: 'Asia/Seoul', unit: 'sample');
  int reads = 0;
  int checks = 0;
  int starts = 0;
  bool allowed = true;
  Completer<void>? delay;
  final banners = <_Banner>[];

  @override
  Future<BannerConfig> configuration() async {
    reads++;
    return config;
  }

  @override
  Future<bool> checkConsent() async {
    checks++;
    return allowed;
  }

  @override
  Future<void> initialize() async {
    starts++;
    await delay?.future;
  }

  @override
  SettingsBannerAd create({
    required String unit,
    required AdSize size,
    required AdRequest request,
    required VoidCallback onLoaded,
    required VoidCallback onFailure,
  }) {
    expect(unit, config.unit);
    expect(size, AdSize.banner);
    expect(request.nonPersonalizedAds, isTrue);
    final banner = _Banner(onLoaded, onFailure);
    banners.add(banner);
    return banner;
  }
}

class _Consent implements ConsentInformation {
  ConsentStatus status = ConsentStatus.notRequired;
  PrivacyOptionsRequirementStatus options =
      PrivacyOptionsRequirementStatus.notRequired;
  bool allowed = true;
  bool offline = false;

  @override
  void requestConsentInfoUpdate(
    ConsentRequestParameters params,
    void Function() success,
    void Function(FormError) failure,
  ) {
    if (offline) {
      failure(FormError(errorCode: 2, message: 'offline'));
    } else {
      success();
    }
  }

  @override
  Future<ConsentStatus> getConsentStatus() async => status;
  @override
  Future<PrivacyOptionsRequirementStatus>
  getPrivacyOptionsRequirementStatus() async => options;
  @override
  Future<bool> canRequestAds() async => allowed;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final banner = find.byKey(_key, skipOffstage: false);
  late _Ads ads;
  Future<void> start(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    final router = createAppRouter();
    addTearDown(() {
      tester.view.reset();
      router.dispose();
    });
    ads = _Ads();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsAdsProvider.overrideWithValue(ads)],
        child: MaterialApp.router(
          theme: AppTheme.light.copyWith(platform: TargetPlatform.android),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> settings(WidgetTester tester) =>
      tap(tester, find.byIcon(Icons.settings_outlined));
  Future<void> home(WidgetTester tester) =>
      tap(tester, find.byIcon(Icons.phone_in_talk_outlined));
  testWidgets('설정을 열 때만 초기화하고 하단에 비개인 맞춤 배너 한 개를 표시한다', (tester) async {
    await start(tester);
    expect(ads.reads, 0);
    expect(ads.starts, 0);
    expect(ads.banners, isEmpty);
    expect(banner, findsNothing);
    await settings(tester);
    expect(find.text('버전 1.0.1'), findsOneWidget);
    expect(ads.starts, 1);
    final ad = ads.banners.single;
    expect(ad.loads, 1);
    expect(banner, findsNothing);
    ad.loaded();
    await tester.pump();
    expect(banner, findsOneWidget);
    expect(tester.getSize(banner), const Size(320, 50));
    expect(
      tester.getTopLeft(banner).dy - tester.getBottomLeft(find.text('앱 정보')).dy,
      greaterThanOrEqualTo(32),
    );
    await tap(tester, find.text('통화 화면 꾸미기'));
    expect(find.byType(CallScreenEditor), findsOneWidget);
    expect(banner, findsNothing);
    expect(ad.disposals, 1);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(ads.banners, hasLength(2));
    ads.banners.last.loaded();
    await tester.pump();
    await home(tester);
    expect(banner, findsNothing);
    expect(ads.banners.last.disposals, 1);
    await tap(tester, find.text('지금'));
    await tap(tester, find.text('10초 후'));
    await tap(tester, find.byIcon(Icons.call));
    expect(find.text('취소'), findsOneWidget);
    expect(banner, findsNothing);
    await tap(tester, find.text('취소'));
    await tap(tester, find.byIcon(Icons.call));
    expect(find.byIcon(Icons.call_end), findsOneWidget);
    expect(banner, findsNothing);
    await tap(tester, find.byIcon(Icons.call));
    expect(find.byType(ActiveCallScreen), findsOneWidget);
    expect(banner, findsNothing);
    await tap(tester, find.byIcon(Icons.call_end));
    expect(banner, findsNothing);
    expect(ads.banners, hasLength(2));
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  test('웹에서는 iOS 브라우저도 광고를 사용하지 않는다', () {
    expect(supportsSettingsAds(TargetPlatform.iOS, web: true), isFalse);
  });
  testWidgets('꾸미기 문구 변경은 설정 목록을 다시 만들거나 배너를 재요청하지 않는다', (tester) async {
    await start(tester);
    await settings(tester);
    final row = find.text('통화 화면 꾸미기');
    final before = tester.widget(row);
    final scope = ProviderScope.containerOf(tester.element(row), listen: false);
    scope
        .read(callScreenConfigProvider.notifier)
        .update((c) => c.copyWith(caption: () => '바꾼 문구'));
    await tester.pump();
    expect(tester.widget(row), same(before));
    expect(ads.banners, hasLength(1));
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  testWidgets('로드 대기와 실패 시 간격도 남지 않고 늦은 콜백은 무시한다', (tester) async {
    await start(tester);
    await settings(tester);
    final ad = ads.banners.single;
    final slot = find.byType(SettingsBanner);
    expect(tester.getSize(slot).height, 0);
    ad.failed();
    ad.loaded();
    await tester.pump();
    expect(tester.getSize(slot).height, 0);
    expect(banner, findsNothing);
    expect(ad.disposals, 1);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  testWidgets('초기화 중 홈으로 돌아오면 요청하지 않는다', (tester) async {
    await start(tester);
    ads.delay = Completer<void>();
    await settings(tester);
    expect(ads.starts, 1);
    await home(tester);
    ads.delay!.complete();
    await tester.pump();
    expect(ads.banners, isEmpty);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  testWidgets('백그라운드에서 배너 해제 후 복귀 시 지역을 다시 확인한다', (tester) async {
    await start(tester);
    await settings(tester);
    final ad = ads.banners.single;
    ad.loaded();
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    ads.config = (region: 'KR', timeZone: 'Europe/Paris', unit: 'sample');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(ad.disposals, 1);
    expect(ads.reads, 2);
    expect(ads.banners, hasLength(1));
    expect(banner, findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  for (final platform in [
    TargetPlatform.android,
    TargetPlatform.macOS,
    TargetPlatform.linux,
  ]) {
    testWidgets('$platform 설정은 SDK에 접근하지 않는다', (tester) async {
      await start(tester);
      await settings(tester);
      expect(ads.reads, 0);
      expect(ads.starts, 0);
      expect(ads.banners, isEmpty);
    }, variant: TargetPlatformVariant.only(platform));
  }
  testWidgets('EEA·영국·스위스·지역 불명은 UMP가 허용해도 광고를 요청하지 않는다', (tester) async {
    await start(tester);
    for (final region in ['DE', 'IS', 'GB', 'CH', '']) {
      ads.config = (region: region, timeZone: 'Asia/Seoul', unit: 'sample');
      await settings(tester);
      expect(tester.getSize(find.byType(SettingsBanner)).height, 0);
      await home(tester);
    }
    expect(ads.checks, 0);
    ads.config = (region: 'KR', timeZone: 'Asia/Seoul', unit: 'sample');
    ads.allowed = false;
    await settings(tester);
    expect(ads.checks, 1);
    expect(ads.starts, 0);
    expect(ads.banners, isEmpty);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  test('최신 UMP 정보에서 동의와 옵션 모두 불필요하고 요청을 허용할 때만 통과', () async {
    final consent = _Consent();
    final service = GoogleSettingsAds(consent: consent);
    for (final status in ConsentStatus.values) {
      consent.status = status;
      expect(await service.checkConsent(), status == ConsentStatus.notRequired);
    }
    consent.status = ConsentStatus.notRequired;
    consent.options = PrivacyOptionsRequirementStatus.required;
    expect(await service.checkConsent(), isFalse);
    consent.options = PrivacyOptionsRequirementStatus.notRequired;
    consent.allowed = false;
    expect(await service.checkConsent(), isFalse);
    consent.allowed = true;
    consent.offline = true;
    expect(await service.checkConsent(), isFalse);
  });
  test('iOS 빌드 검사에서 릴리스 샘플 ID를 거부하고 실제 ID는 허용한다', () async {
    final config = File('ios/Flutter/Ads.xcconfig').readAsStringSync();
    String value(String name) =>
        RegExp('^$name = (.+)', multiLine: true).firstMatch(config)!.group(1)!;
    final app = value('ADS_TEST_APP_ID');
    final unit = value('ADS_TEST_BANNER_ID');
    const otherApp = 'ca-app-pub-1111111111111111~0000000000';
    const otherUnit = 'ca-app-pub-1111111111111111/0000000000';
    Future<int> validate(String mode, String appId, String unitId) async {
      final result = await Process.run(
        '/bin/sh',
        ['ios/Flutter/validate_ads.sh'],
        environment: {
          'CONFIGURATION': mode,
          'ADS_TEST_APP_ID': app,
          'ADS_TEST_BANNER_ID': unit,
          'ADS_APP_ID': appId,
          'ADS_BANNER_ID': unitId,
        },
      );
      return result.exitCode;
    }

    expect(await validate('Debug', app, unit), 0);
    expect(await validate('Debug', otherApp, otherUnit), isNot(0));
    expect(await validate('Release', app, otherUnit), isNot(0));
    expect(await validate('Release', otherApp, unit), isNot(0));
    expect(await validate('Release', otherApp, otherUnit), 0);
    expect(await validate('Profile', app, unit), 0);
    expect(await validate('Profile', otherApp, otherUnit), isNot(0));
  });
  test('Release 설정은 실제 AdMob ID이고 Debug와 Profile은 테스트 ID다', () {
    final config = File('ios/Flutter/Ads.xcconfig').readAsStringSync();
    String value(String name) =>
        RegExp('^$name = (.+)', multiLine: true).firstMatch(config)!.group(1)!;
    expect(value('ADS_APP_ID_Release'), 'ca-app-pub-4525261509519201~3169699485');
    expect(
      value('ADS_BANNER_ID_Release'),
      'ca-app-pub-4525261509519201/5306430742',
    );
    for (final mode in ['Debug', 'Profile']) {
      expect(value('ADS_APP_ID_$mode'), r'$(ADS_TEST_APP_ID)');
      expect(value('ADS_BANNER_ID_$mode'), r'$(ADS_TEST_BANNER_ID)');
    }
    expect(value('ADS_TEST_APP_ID'), 'ca-app-pub-3940256099942544~1458002511');
    expect(
      value('ADS_TEST_BANNER_ID'),
      'ca-app-pub-3940256099942544/2934735716',
    );
    expect(config, isNot(contains('ADS_EU_MESSAGE_VERIFIED')));
    expect(
      File('ios/Flutter/validate_ads.sh').readAsStringSync(),
      isNot(contains('ADS_EU_MESSAGE_VERIFIED')),
    );
  });
}
