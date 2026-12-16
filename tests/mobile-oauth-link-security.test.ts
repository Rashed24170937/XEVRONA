import test from 'node:test';
import assert from 'node:assert/strict';
import { isMobileOAuthLinkIntentUsable, MOBILE_OAUTH_LINK_TOKEN_PATTERN, sha256MobileOAuthLinkToken } from '../lib/mobile-oauth-link-security';

test('account-link tokens are high-entropy URL-safe values and are stored as hashes', () => {
  const token = 'AbCdEf0123456789_-AbCdEf0123456789_-AbCdEf0123456789_-';
  assert.equal(MOBILE_OAUTH_LINK_TOKEN_PATTERN.test(token), true);
  assert.notEqual(sha256MobileOAuthLinkToken(token), token);
  assert.equal(sha256MobileOAuthLinkToken(token).length, 64);
});

test('link intent requires the expected provider and an unused unexpired token', () => {
  const now = new Date('2026-12-16T00:00:00.000Z');
  assert.equal(isMobileOAuthLinkIntentUsable({ provider: 'google', expectedProvider: 'google', usedAt: null, expiresAt: new Date(now.getTime() + 1), now }), true);
  assert.equal(isMobileOAuthLinkIntentUsable({ provider: 'facebook', expectedProvider: 'google', usedAt: null, expiresAt: new Date(now.getTime() + 1), now }), false);
  assert.equal(isMobileOAuthLinkIntentUsable({ provider: 'google', expectedProvider: 'google', usedAt: new Date(now.getTime() - 1), expiresAt: new Date(now.getTime() + 1), now }), false);
  assert.equal(isMobileOAuthLinkIntentUsable({ provider: 'google', expectedProvider: 'google', usedAt: null, expiresAt: now, now }), false);
});
