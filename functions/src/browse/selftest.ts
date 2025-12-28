// Lightweight self-test (no test runner) to validate helpers compile and behave.
// Run manually with: node lib/browse/selftest.js

import { isPrivateIp, normalizeAndValidateUrl, normalizeValidateAndResolveUrl } from './security';

function assert(cond: boolean, msg: string) {
  if (!cond) throw new Error(`Assertion failed: ${msg}`);
}

export async function runBrowseSelfTest() {
  assert(isPrivateIp('127.0.0.1') === true, '127.0.0.1 should be private');
  assert(isPrivateIp('10.0.0.1') === true, '10.0.0.1 should be private');
  assert(isPrivateIp('192.168.1.1') === true, '192.168.1.1 should be private');
  assert(isPrivateIp('::1') === true, '::1 should be private');
  assert(isPrivateIp('8.8.8.8') === false, '8.8.8.8 should not be private');

  const blockedFile = (() => {
    try {
      normalizeAndValidateUrl('file:///etc/passwd');
      return false;
    } catch {
      return true;
    }
  })();
  assert(blockedFile, 'file:// should be blocked');

  const blockedCreds = (() => {
    try {
      normalizeAndValidateUrl('http://user:pass@example.com');
      return false;
    } catch {
      return true;
    }
  })();
  assert(blockedCreds, 'credentials should be blocked');

  const ok = normalizeAndValidateUrl('https://example.com');
  assert(ok.hostname === 'example.com', 'example.com should parse');

  const blockedLocalhostDns = (() => {
    try {
      return normalizeValidateAndResolveUrl('http://localhost/').then(
        () => false,
        () => true
      );
    } catch {
      return Promise.resolve(true);
    }
  })();
  assert(await blockedLocalhostDns, 'localhost should be blocked even with DNS validation');

  // eslint-disable-next-line no-console
  console.log('browse selftest: OK');
}

if (require.main === module) {
  runBrowseSelfTest().catch((e) => {
    // eslint-disable-next-line no-console
    console.error('browse selftest: FAIL', e);
    process.exitCode = 1;
  });
}
