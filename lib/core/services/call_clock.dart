import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 타이머가 멈춘 동안에도 예약 시각과 통화 시간을 같은 기준으로 계산한다.
final callClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
