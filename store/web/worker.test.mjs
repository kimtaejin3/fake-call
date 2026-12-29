import assert from 'node:assert/strict';
import test from 'node:test';
import worker from './worker.js';

test('개인정보처리방침에 버전 대신 시행일을 연월일로 표시한다', async () => {
  const response = await worker.fetch(new Request('https://example.com/privacy'));
  assert.equal(response.status, 200);
  const html = await response.text();
  assert.match(html, /<h1>개인정보처리방침<\/h1>/);
  assert.match(html, /시행일: \d{4}년 \d{1,2}월 \d{1,2}일/);
  assert.doesNotMatch(html, /핑계콜 1\.0\.1부터 적용해요/);
});

test('/app-ads.txt는 AdMob 확인 줄을 text/plain으로 돌려준다', async () => {
  const response = await worker.fetch(new Request('https://example.com/app-ads.txt'));
  assert.equal(response.status, 200);
  assert.match(response.headers.get('content-type') ?? '', /^text\/plain/);
  assert.equal((await response.text()).trim(), 'google.com, pub-4525261509519201, DIRECT, f08c47fec0942fa0');
});

test('다른 경로는 계속 HTML 페이지를 돌려준다', async () => {
  for (const path of ['/', '/privacy', '/app-ads.txt/extra']) {
    const response = await worker.fetch(new Request('https://example.com' + path));
    assert.match(response.headers.get('content-type') ?? '', /^text\/html/);
  }
});
