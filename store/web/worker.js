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
<p><b>요금이 드나요?</b><br>무료이고, 통신 요금도 들지 않아요.</p>
<p><a href="/privacy">개인정보처리방침</a></p>`);

const privacy = page('핑계콜 개인정보처리방침', `
<h1>개인정보처리방침</h1>
<p class="muted">시행일: 2026년 12월 1일</p>
<p>핑계콜(이하 "앱")은 이용자의 개인정보를 수집하지 않습니다.</p>
<h2>수집하는 정보</h2>
<p>앱은 이름, 연락처, 위치, 기기 식별자 등 어떤 개인정보도 수집하거나 외부 서버로 보내지 않습니다. 회원가입이 없고, 광고나 분석 도구도 쓰지 않습니다.</p>
<h2>기기에만 저장되는 정보</h2>
<p>전화 화면에 띄울 이름, 통화 화면 꾸미기 설정, 예약 시간 같은 설정은 이용자의 기기 안에만 저장되며, 앱을 삭제하면 함께 지워집니다.</p>
<h2>사진 접근</h2>
<p>통화 화면 배경으로 쓸 사진을 직접 고를 때에만 사진 보관함에 접근합니다. 고른 사진은 기기 안에 복사해 배경으로만 쓰고, 외부로 전송하지 않습니다.</p>
<h2>제3자 제공</h2>
<p>수집하는 정보가 없으므로 제3자에게 제공하는 정보도 없습니다.</p>
<h2>문의</h2>
<p><a href="https://github.com/kimtaejin3/fake-call/issues">GitHub 이슈</a>로 문의해 주세요.</p>
<h2>변경</h2>
<p>이 방침이 바뀌면 이 페이지에 시행일과 함께 알립니다.</p>`);

export default {
  fetch(req) {
    const { pathname } = new URL(req.url);
    const html = pathname.startsWith('/privacy') ? privacy : support;
    return new Response(html, { headers: { 'content-type': 'text/html; charset=utf-8' } });
  },
};
