#!/bin/sh
# Runner의 Flutter 빌드 단계에서 실행한다. Dart assert는 Release에서 제거된다.
set -eu
fail() {
  echo "error: AdMob — $1 (Flutter/Ads.xcconfig)" >&2
  exit 1
}

case "${CONFIGURATION:-}" in
  Debug|Profile)
    case "$ADS_APP_ID/$ADS_BANNER_ID" in
      ca-app-pub-3940256099942544~*/ca-app-pub-3940256099942544/*) ;;
      *) fail "Google 샘플 게시자 ID를 사용하세요." ;;
    esac
    [ "$ADS_APP_ID" = "$ADS_TEST_APP_ID" ] && [ "$ADS_BANNER_ID" = "$ADS_TEST_BANNER_ID" ] ||
      fail "Debug와 Profile은 테스트 ID만 사용할 수 있습니다."
    ;;
  Release)
    for id in "$ADS_APP_ID" "$ADS_BANNER_ID"; do
      case "$id" in
        ""|ca-app-pub-3940256099942544*) fail "Release에 샘플 앱 ID 또는 테스트 배너 ID가 남았습니다." ;;
      esac
    done
    echo "$ADS_APP_ID" | grep -Eq '^ca-app-pub-[0-9]{16}~[0-9]{10}$' || fail "앱 ID 형식을 확인하세요."
    echo "$ADS_BANNER_ID" | grep -Eq '^ca-app-pub-[0-9]{16}/[0-9]{10}$' || fail "배너 ID 형식을 확인하세요."
    [ "$ADS_EU_MESSAGE_VERIFIED" = YES ] || fail "유럽 메시지 게시와 지역 차단 검증이 필요합니다."
    ;;
  *) fail "알 수 없는 빌드 구성입니다." ;;
esac
