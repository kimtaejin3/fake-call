import 'package:ai_fake_call/core/router/app_router.dart';
import 'package:ai_fake_call/core/services/call_clock.dart';
import 'package:ai_fake_call/core/theme/app_theme.dart';
import 'package:ai_fake_call/features/history/application/call_history_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;
  late ProviderContainer container;
  Future<void> openApp(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    now = DateTime.utc(2026);
    container = ProviderContainer(
      overrides: [callClockProvider.overrideWithValue(() => now)],
    );
    final router = createAppRouter();
    addTearDown(() {
      tester.view.reset();
      router.dispose();
      container.dispose();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light.copyWith(platform: TargetPlatform.android),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> answer(WidgetTester tester) async {
    await tap(tester, find.byIcon(Icons.call));
    await tap(tester, find.byIcon(Icons.call));
    expect(find.text('00:00'), findsOneWidget);
  }

  testWidgets('첫 통화를 직접 끊어도 두 번째 통화가 자동으로 끝난다', (tester) async {
    await openApp(tester);
    await answer(tester);
    await tap(tester, find.byIcon(Icons.call_end));
    await answer(tester);
    await tester.pump(const Duration(seconds: 50));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('지금'), findsOneWidget);
    expect(container.read(callHistoryProvider), hasLength(2));
  });

  testWidgets('복귀 즉시 통화시간을 보정하고 다음 틱 전 종료 시 기록도 갱신한다', (tester) async {
    await openApp(tester);
    await answer(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = now.add(const Duration(seconds: 65));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('01:05'), findsOneWidget);
    now = now.add(const Duration(seconds: 1));
    await tap(tester, find.byIcon(Icons.call_end));
    expect(container.read(callHistoryProvider).single.durationSeconds, 66);
  });
  testWidgets('예약 마감 직전 취소하면 화면 전환 중 진동하지 않는다', (tester) async {
    await openApp(tester);
    await tap(tester, find.text('지금'));
    await tap(tester, find.text('10초 후'));
    await tap(tester, find.byIcon(Icons.call));
    expect(find.text('취소'), findsOneWidget);
    int pulses = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') pulses++;
        return null;
      },
    );
    await tester.tap(find.text('취소'));
    await tester.pump();
    now = now.add(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('지금'), findsOneWidget);
    expect(pulses, 0);
  });
  testWidgets('홈의 통화 시작 버튼을 화면 읽기로 구분한다', (tester) async {
    await openApp(tester);
    expect(find.bySemanticsLabel('가짜 전화 시작'), findsOneWidget);
  });
}
