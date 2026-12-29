// 핑계콜 App Store용 지원 페이지(/)와 개인정보처리방침(/privacy).
const css = `body{font-family:-apple-system,BlinkMacSystemFont,"Apple SD Gothic Neo",sans-serif;max-width:640px;margin:40px auto;padding:0 20px;line-height:1.7;color:#1c1c1e}h1{font-size:24px}h2{font-size:18px;margin-top:28px}a{color:#5b4bdb}.muted{color:#6e6e73;font-size:14px}`;
const page = (title, body) => `<!doctype html><html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${title}</title><style>${css}</style></head><body>${body}</body></html>`;

const support = page('핑계콜 지원', `
<h1>핑계콜 - 가짜전화</h1>
<p>자리를 뜰 핑계가 필요할 때, 원하는 시간에 진짜 같은 전화가 걸려 오게 하는 앱이에요.</p>
<h2>문의</h2>
<p>사용 중 문제나 제안은 <a href="https://github.com/kimtaejin3/fake-call/issues">GitHub 이슈</a>로 남겨 주세요.</p>
<h2>자주 묻는 질문</h2>
<p><b>진짜 전화가 걸려 오나요?</b><br>아니요. 앱 안에서 전화가 오는 화면을 보여줄 뿐, 실제 통화나 문자는 하지 않아요.</p>
<p><b>요금이 드나요?</b><br>앱은 무료예요. 실제 통화료는 들지 않지만 광고를 불러올 때 데이터 요금이 들 수 있어요.</p>
<p><a href="/privacy">개인정보처리방침</a></p>`);

const privacy = page('핑계콜 개인정보처리방침', `
<h1>개인정보처리방침</h1>
<p class="muted">시행일: 2026년 12월 29일</p>
<p>회원가입 없이 쓸 수 있어요. 가짜 전화는 앱 안에서만 이뤄져요. 연락처를 읽거나 마이크로 녹음하지 않아요.</p>
<h2>전화에 쓰는 정보</h2>
<p>마지막으로 사용한 이름, 저장한 이름 목록, 벨소리와 화면 설정은 기기에 보관해요. 예약 시간과 가짜 통화 기록은 앱을 실행하는 동안에만 기억해요.</p>
<p>배경 사진은 직접 고를 때만 사진 보관함에 접근해 기기에 복사해요. 앱은 이름, 사진, 통화 기록을 외부에 보내거나 광고에 쓰지 않아요. 앱을 삭제하면 앱에 저장한 정보와 사진 사본은 지워지고 보관함의 원본은 남아요.</p>
<h2>설정 화면의 광고</h2>
<p>iOS 설정 탭 맨 아래에 Google AdMob 배너 한 개가 보일 수 있어요. 홈이나 전화 화면에는 광고가 없어요. 관심사에 맞춘 광고는 요청하지 않아요. 앱 추적 권한을 요청하지 않고 Apple 광고 식별자(IDFA)도 사용하지 않아요.</p>
<p>설정을 열면 기기의 지역과 시간대를 먼저 확인해요. 한국 지역과 서울 시간대로 설정된 기기에서는 Google에 광고를 보여 줘도 되는지 확인해요. 이때 광고가 뜨지 않아도 Google에 IP 주소와 앱·기기 정보가 전달될 수 있어요. 동의가 필요하거나 확인에 실패하면 광고를 요청하지 않아요.</p>
<h2>Google이 처리할 수 있는 정보</h2>
<p>비개인 맞춤 광고에도 정보가 쓰여요. Google은 광고를 보여 주고 효과를 분석하거나 오류를 고치기 위해 다음 정보를 수집할 수 있어요.</p>
<ul>
<li>IP 주소로 추정한 대략적인 위치, 앱이나 기기를 구분하는 식별자</li>
<li>본 광고와 누른 광고, 앱 실행이나 동영상 시청 같은 이용 정보</li>
<li>오류 기록, 실행 시간, 멈춤이나 배터리 사용량 같은 성능 정보</li>
</ul>
<p>Google은 광고를 제공하는 다른 업체와 일부 정보를 공유할 수 있어요. 정보의 이용과 보관, 삭제 방법은 <a href="https://policies.google.com/technologies/partner-sites?hl=ko">Google의 파트너 앱 정보 이용 안내</a>와 <a href="https://policies.google.com/privacy?hl=ko">Google 개인정보처리방침</a>에서 확인할 수 있어요.</p>
<h2>문의</h2>
<p><a href="https://github.com/kimtaejin3/fake-call/issues">GitHub 이슈</a>로 문의해 주세요.</p>
<h2>변경</h2>
<p>이 방침이 바뀌면 이 페이지에 시행일과 함께 알립니다.</p>`);

// AdMob 앱 확인용. 개발자 웹사이트 루트의 /app-ads.txt 에서 제공한다.
const appAds = 'google.com, pub-4525261509519201, DIRECT, f08c47fec0942fa0\n';

export default {
  fetch(req) {
    const { pathname } = new URL(req.url);
    if (pathname === '/app-ads.txt') {
      return new Response(appAds, { headers: { 'content-type': 'text/plain; charset=utf-8' } });
    }
    const html = pathname.startsWith('/privacy') ? privacy : support;
    return new Response(html, { headers: { 'content-type': 'text/html; charset=utf-8' } });
  },
};
