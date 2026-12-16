import test from 'node:test';
import assert from 'node:assert/strict';
import {
  createTwilioPhoneRateLimitKey,
  TWILIO_PHONE_RATE_LIMIT_NAME,
} from '../lib/twilio-verify-rate-limit';

const secret = 'xevrona-ci-auth-secret-with-more-than-32-characters';

test('phone rate-limit key is stable and does not expose the phone number', () => {
  const key = createTwilioPhoneRateLimitKey('+8801712345678', secret);
  assert.equal(key, createTwilioPhoneRateLimitKey('+8801712345678', secret));
  assert.equal(key.includes('01712345678'), false);
  assert.match(key, /^[a-f0-9]{64}$/);
});

test('different phone numbers receive different rate-limit keys', () => {
  assert.notEqual(
    createTwilioPhoneRateLimitKey('+8801712345678', secret),
    createTwilioPhoneRateLimitKey('+8801812345678', secret),
  );
});

test('phone rate-limit key requires a strong server secret', () => {
  assert.throws(
    () => createTwilioPhoneRateLimitKey('+8801712345678', 'short'),
    /at least 32 characters/,
  );
});

test('rate-limit resource uses a stable non-PII unique name', () => {
  assert.equal(TWILIO_PHONE_RATE_LIMIT_NAME, 'xevrona_phone_number');
});
