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
