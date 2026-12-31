import 'package:ai_fake_call/core/services/app_pulse_service.dart';
import 'package:ai_fake_call/core/storage/preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('skips in debug mode', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var calls = 0;
    await AppPulseService.reportFirstLaunchIfNeeded(
      prefs,
      releaseModeOverride: false,
      sender: (_, __) async {
        calls++;
        return 200;
      },
    );
    expect(calls, 0);
    expect(prefs.getBool(AppPulseService.sentKey), isNull);
  });

  test('skips existing user with local prefs and marks sent', () async {
    SharedPreferences.setMockInitialValues({PrefKeys.ringtoneMode: 'bell'});
    final prefs = await SharedPreferences.getInstance();
    var calls = 0;
    await AppPulseService.reportFirstLaunchIfNeeded(
      prefs,
      releaseModeOverride: true,
      platformOverride: 'ios',
      sender: (_, __) async {
        calls++;
        return 200;
      },
    );
    expect(calls, 0);
    expect(prefs.getBool(AppPulseService.sentKey), isTrue);
  });

  test('sends on first launch and marks sent only after 2xx', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    Map<String, Object>? sentBody;
    await AppPulseService.reportFirstLaunchIfNeeded(
      prefs,
      releaseModeOverride: true,
      platformOverride: 'ios',
      sender: (_, body) async {
        sentBody = body;
        return 500;
      },
    );
    expect(sentBody, isNotNull);
    expect(prefs.getBool(AppPulseService.sentKey), isNull);

    await AppPulseService.reportFirstLaunchIfNeeded(
      prefs,
      releaseModeOverride: true,
      platformOverride: 'ios',
      sender: (_, body) async {
        sentBody = body;
        return 200;
      },
    );
    expect(sentBody, {
      'app': 'excusecall',
      'platform': 'ios',
      'version': '1.0.1',
      'type': 'new_user',
    });
    expect(prefs.getBool(AppPulseService.sentKey), isTrue);
  });
}
