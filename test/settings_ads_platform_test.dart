import 'dart:io';

import 'package:ai_fake_call/core/services/settings_ads.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Runner는 광고 모듈을 직접 가져오지 않고 두 설정을 런타임에 적용한다', () {
    final delegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    final bridge = File('ios/Runner/Runner-Bridging-Header.h')
        .readAsStringSync();
    final settings = File('ios/Runner/SettingsAds.h').readAsStringSync();
    for (final source in [delegate, bridge, settings]) {
      expect(source, isNot(contains('GoogleMobileAds')));
    }
    expect(bridge, contains('#import "SettingsAds.h"'));
    expect(delegate, contains('guard FCPrepareSettingsAds()'));
    expect(settings, contains('NSClassFromString(@"GADMobileAds")'));
    expect(settings, contains('audioSessionIsApplicationManaged = YES'));
    expect(settings, contains('coarseLocationCollectionEnabled = NO'));
  });

  test('iOS prepare 오류 시 SDK에 접근하지 않고 다음 초기화에서 다시 확인한다', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const settings = MethodChannel('excusecall/settings_ads');
    const sdk = MethodChannel('plugins.flutter.io/google_mobile_ads');
    final calls = <String>[];
    messenger.setMockMethodCallHandler(settings, (call) async {
      calls.add(call.method);
      throw PlatformException(code: 'ads_configuration_unavailable');
    });
    messenger.setMockMethodCallHandler(sdk, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(settings, null);
      messenger.setMockMethodCallHandler(sdk, null);
    });

    final ads = GoogleSettingsAds();
    for (var i = 0; i < 2; i++) {
      await expectLater(
        ads.initialize(),
        throwsA(
          isA<PlatformException>().having(
            (error) => error.code,
            'code',
            'ads_configuration_unavailable',
          ),
        ),
      );
    }
    expect(calls, ['prepare', 'prepare']);
  });

  test('Android 매니페스트는 iOS 설정 없이 Android 샘플 앱 ID를 제공한다', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    final ios = File('ios/Flutter/Ads.xcconfig').readAsStringSync();
    expect(gradle, isNot(contains('../ios/')));
    expect(gradle, isNot(contains('Ads.xcconfig')));
    expect(ios, isNot(contains('ANDROID_ADS_SAMPLE_APP_ID')));
    expect(
      manifest,
      matches(
        RegExp(
          r'<meta-data\s+android:name="com\.google\.android\.gms\.ads\.APPLICATION_ID"'
          r'\s+android:value="ca-app-pub-3940256099942544~3347511713"',
        ),
      ),
    );
  });
}
