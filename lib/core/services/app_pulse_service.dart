import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../storage/preferences.dart';

typedef PulseSender = Future<int> Function(Uri uri, Map<String, Object> body);

/// 첫 실행(신규 설치) 시 익명 설치 이벤트만 1회 전송한다.
/// 개인정보·기기 식별자는 보내지 않으며, 중복 방지는 기기 내 SharedPreferences로 처리한다.
class AppPulseService {
  static const sentKey = 'app_pulse_first_launch_sent_v1';
  static const appId = 'excusecall';
  static const appVersion = '1.0.1';
  static final endpoint = Uri.parse('https://app-pulse.builder-lab.workers.dev/e');

  static const _existingUserKeys = <String>{
    PrefKeys.ringtoneMode,
    PrefKeys.lastCallerName,
    PrefKeys.callBackground,
    PrefKeys.callerTags,
    PrefKeys.callScreen,
  };

  static Future<void> reportFirstLaunchIfNeeded(
    SharedPreferences prefs, {
    bool? releaseModeOverride,
    String? platformOverride,
    PulseSender? sender,
  }) async {
    final isRelease = releaseModeOverride ?? kReleaseMode;
    if (!isRelease) return;

    if (prefs.getBool(sentKey) == true) return;

    // 기존 사용자는 로컬 설정이 이미 존재하므로 신규로 보고하지 않고 완료 표시만 남긴다.
    final keys = prefs.getKeys();
    final hasExistingData = keys.any((k) => k != sentKey && (_existingUserKeys.contains(k) || k.isNotEmpty));
    if (hasExistingData) {
      await prefs.setBool(sentKey, true);
      return;
    }

    final platform = platformOverride ?? _detectPlatform();
    final payload = <String, Object>{
      'app': appId,
      'platform': platform,
      'version': appVersion,
      'type': 'new_user',
    };

    try {
      final status = await (sender ?? _defaultSend)(endpoint, payload);
      if (status >= 200 && status < 300) {
        await prefs.setBool(sentKey, true);
      }
    } catch (_) {
      // 네트워크 오류는 무시하고 다음 실행에 재시도한다.
    }
  }

  static String _detectPlatform() {
    if (Platform.isIOS) return 'ios';
    if (Platform.isAndroid) return 'android';
    return 'unknown';
  }

  static Future<int> _defaultSend(Uri uri, Map<String, Object> body) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final req = await client.postUrl(uri).timeout(const Duration(seconds: 6));
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(body));
      final resp = await req.close().timeout(const Duration(seconds: 6));
      await resp.drain<void>();
      return resp.statusCode;
    } finally {
      client.close(force: true);
    }
  }
}
