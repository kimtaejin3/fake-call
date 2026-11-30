import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ai_fake_call/core/router/app_router.dart';
import 'package:ai_fake_call/core/storage/preferences.dart';
import 'package:ai_fake_call/core/theme/app_theme.dart';
import 'package:ai_fake_call/core/theme/call_screen_config.dart';
import 'package:ai_fake_call/core/theme/call_theme.dart';

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// 통화 화면 꾸미기 설정이 실제 수신/통화 화면에 반영되는지 검증한다.
void main() {
  group('CallScreenConfig', () {
    test('스타일마다 기본 요소가 다르다', () {
      const config = CallScreenConfig.defaults;
      expect(config.captionFor(CallStyle.ios), '휴대전화');
      expect(config.captionFor(CallStyle.android), '수신 전화');
      expect(config.showAvatarFor(CallStyle.ios), isFalse);
      expect(config.showAvatarFor(CallStyle.android), isTrue);
      expect(config.showNumberFor(CallStyle.ios), isFalse);
      expect(config.showNumberFor(CallStyle.android), isTrue);
    });

    test('JSON 으로 저장했다 읽으면 같은 값', () {
      const config = CallScreenConfig(
        styleMode: CallStyleMode.android,
        caption: '집',
        showCaption: false,
        showNumber: true,
        number: '010-1111-2222',
        showAvatar: false,
        showSecondaryActions: false,
        customColors: [Color(0xFF112233), Color(0xFF445566)],
        answerMode: AnswerMode.swipe,
      );
      final restored = CallScreenConfig.fromJson(
        jsonDecode(jsonEncode(config.toJson())),
      );
      expect(restored, config);
    });

    test('모르는 값은 기본값으로', () {
      final restored = CallScreenConfig.fromJson({
        'styleMode': 'windows_phone',
        'showCaption': 'yes',
        'customColors': [1],
      });
      expect(restored, CallScreenConfig.defaults);
    });
  });

  Future<void> goToIncoming(
    WidgetTester tester,
    TargetPlatform platform,
    CallScreenConfig config,
  ) async {
    SharedPreferences.setMockInitialValues({
      PrefKeys.callScreen: jsonEncode(config.toJson()),
    });
    final prefs = await SharedPreferences.getInstance();

    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light.copyWith(platform: platform),
          routerConfig: createAppRouter(),
        ),
      ),
    );
    await settle(tester);

    await tester.tap(find.text('30초 후'));
    await settle(tester);
    await tester.tap(find.text('지금'));
    await settle(tester);
    await tester.tap(find.byIcon(Icons.call));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('아이폰 기기에서도 안드로이드형을 고르면 안드로이드형으로', (tester) async {
    await goToIncoming(
      tester,
      TargetPlatform.iOS,
      const CallScreenConfig(styleMode: CallStyleMode.android),
    );

    expect(find.text('수신 전화'), findsOneWidget);
    expect(find.text('음성 사서함'), findsNothing);
  });

  testWidgets('문구·번호·보조 버튼 설정이 수신 화면에 반영된다', (tester) async {
    await goToIncoming(
      tester,
      TargetPlatform.iOS,
      const CallScreenConfig(
        caption: '직장',
        showNumber: true,
        number: '02-123-4567',
        showSecondaryActions: false,
      ),
    );

    expect(find.text('직장'), findsOneWidget);
    expect(find.text('휴대전화'), findsNothing);
    expect(find.text('02-123-4567'), findsOneWidget);
    expect(find.text('메시지 보내기'), findsNothing);
    expect(find.text('응답'), findsOneWidget);
  });

  testWidgets('번호를 끄면 안드로이드형에서도 번호가 없다', (tester) async {
    await goToIncoming(
      tester,
      TargetPlatform.android,
      const CallScreenConfig(showNumber: false, showAvatar: false),
    );

    expect(find.textContaining('010-'), findsNothing);
    expect(find.text('엄마'), findsOneWidget);
  });

  testWidgets('설정이 통화 중 화면에도 이어진다', (tester) async {
    await goToIncoming(
      tester,
      TargetPlatform.iOS,
      const CallScreenConfig(showNumber: true, number: '02-123-4567'),
    );
    await tester.tap(find.byIcon(Icons.call));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('02-123-4567'), findsOneWidget);
    expect(find.text('종료'), findsOneWidget);
  });

  group('밀어서 받기', () {
    testWidgets('아이폰형: 슬라이더를 끝까지 밀면 통화 화면으로', (tester) async {
      await goToIncoming(
        tester,
        TargetPlatform.iOS,
        const CallScreenConfig(answerMode: AnswerMode.swipe),
      );

      expect(find.text('밀어서 응답하기'), findsOneWidget);
      expect(find.text('거절'), findsNothing);

      // 반만 밀면 제자리로 돌아오고 수신 화면에 남는다.
      final knob = find.byKey(const ValueKey('slide-to-answer-knob'));
      await tester.drag(knob, const Offset(100, 0));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('밀어서 응답하기'), findsOneWidget);

      await tester.drag(knob, const Offset(320, 0));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('종료'), findsOneWidget);
    });

    testWidgets('안드로이드형: 위로 밀면 받고', (tester) async {
      await goToIncoming(
        tester,
        TargetPlatform.android,
        const CallScreenConfig(answerMode: AnswerMode.swipe),
      );

      expect(find.text('위로 스와이프하여 전화 받기'), findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('swipe-to-answer-button')),
        const Offset(0, -150),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('음소거'), findsOneWidget);
    });

    testWidgets('안드로이드형: 아래로 밀면 거절하고 홈으로', (tester) async {
      await goToIncoming(
        tester,
        TargetPlatform.android,
        const CallScreenConfig(answerMode: AnswerMode.swipe),
      );

      await tester.drag(
        find.byKey(const ValueKey('swipe-to-answer-button')),
        const Offset(0, 150),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('위로 스와이프하여 전화 받기'), findsNothing);
      expect(find.text('음소거'), findsNothing);
    });
  });
}
