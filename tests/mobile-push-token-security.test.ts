import test from 'node:test';
import assert from 'node:assert/strict';
import {
  isMobilePushPlatform,
  isValidMobilePushToken,
} from '../lib/mobile-push-token-security';

test('accepts a plausible Firebase registration token without whitespace', () => {
  assert.equal(isValidMobilePushToken('fcm-token_1234567890-abcdefghijklmnopqrstuvwxyz'), true);
});

test('rejects malformed or oversized registration tokens', () => {
  assert.equal(isValidMobilePushToken('short'), false);
  assert.equal(isValidMobilePushToken('token with spaces 123456789'), false);
  assert.equal(isValidMobilePushToken('x'.repeat(4097)), false);
  assert.equal(isValidMobilePushToken(null), false);
});

test('only Android and iOS are accepted as mobile platforms', () => {
  assert.equal(isMobilePushPlatform('android'), true);
  assert.equal(isMobilePushPlatform('ios'), true);
  assert.equal(isMobilePushPlatform('web'), false);
});
