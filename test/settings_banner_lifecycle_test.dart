import 'dart:async';

import 'package:ai_fake_call/core/services/settings_ads.dart';
import 'package:ai_fake_call/features/settings/presentation/settings_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class _Ad implements SettingsBannerAd {
  _Ad(this.loaded, this.failed);

  final VoidCallback loaded;
  final VoidCallback failed;
  int loads = 0;
  int disposals = 0;
  Completer<void>? disposal;

  @override
  Future<void> load() async => loads++;

  @override
  Widget view() => SizedBox.expand(key: ObjectKey(this));

  @override
  Future<void> dispose() async {
    disposals++;
    await disposal?.future;
  }
}

class _Ads implements SettingsAds {
  int reads = 0;
  final banners = <_Ad>[];

  @override
  Future<BannerConfig> configuration() async {
    reads++;
    return (region: 'KR', timeZone: 'Asia/Seoul', unit: 'test');
  }

  @override
  Future<bool> checkConsent() async => true;

  @override
  Future<void> initialize() async {}

  @override
  _Ad create({
    required String unit,
    required AdSize size,
    required AdRequest request,
    required VoidCallback onLoaded,
    required VoidCallback onFailure,
  }) {
    final ad = _Ad(onLoaded, onFailure);
    banners.add(ad);
    return ad;
  }
}

void main() {
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  Future<_Ads> open(WidgetTester tester, AppLifecycleState? state) async {
    final ads = _Ads();
    if (state != null) tester.binding.handleAppLifecycleStateChanged(state);
    expect(tester.binding.lifecycleState, state);
    // 백그라운드에서도 슬롯이 생성되는 첫 프레임을 실행한다.
    tester.binding.scheduleForcedFrame();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsAdsProvider.overrideWithValue(ads)],
        child: const MaterialApp(home: SettingsBanner()),
      ),
    );
    expect(find.byType(SettingsBanner), findsOneWidget);
    return ads;
  }

  for (final state in [
    null,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    testWidgets('설정 진입 시 $state 상태에서 복귀 알림 없이 로드한다', (tester) async {
      final ads = await open(tester, state);
      expect(ads.banners.single.loads, 1);
      ads.banners.single.loaded();
      await tester.pump();
      expect(find.byKey(ObjectKey(ads.banners.single)), findsOneWidget);
    }, variant: ios);
  }

  for (final state in [
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.detached,
  ]) {
    testWidgets('설정 진입 시 $state 상태에서는 화면이 보일 때까지 미룬다', (tester) async {
      final ads = await open(tester, state);
      expect(ads.reads, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(ads.banners.single.loads, 1);
    }, variant: ios);
  }

  testWidgets('복귀하면 표시 중인 배너를 숨기고 해제 완료 후에만 새 요청을 시작한다', (tester) async {
    final ads = await open(tester, AppLifecycleState.resumed);
    final old = ads.banners.single;
    old.loaded();
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.byKey(ObjectKey(old)), findsOneWidget);
    old.disposal = Completer<void>();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(old.disposals, 1);
    expect(find.byKey(ObjectKey(old)), findsNothing);
    expect(ads.reads, 1);
    old.disposal!.complete();
    await tester.pump();
    expect(ads.banners, hasLength(2));
    expect(ads.banners.last.loads, 1);
  }, variant: ios);

  testWidgets('교체 전 요청의 늦은 성공과 실패는 새 배너를 표시하거나 해제하지 않는다', (tester) async {
    final ads = await open(tester, AppLifecycleState.inactive);
    final old = ads.banners.single;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(old.disposals, 1);
    expect(ads.banners, hasLength(2));
    final next = ads.banners.last;
    old.loaded();
    await tester.pump();
    expect(find.byKey(ObjectKey(next)), findsNothing);
    next.loaded();
    await tester.pump();
    old.failed();
    await tester.pump();
    expect(find.byKey(ObjectKey(next)), findsOneWidget);
    expect(next.disposals, 0);
    await tester.pumpWidget(const SizedBox());
    expect(old.disposals, 1);
    expect(next.disposals, 1);
  }, variant: ios);
}
