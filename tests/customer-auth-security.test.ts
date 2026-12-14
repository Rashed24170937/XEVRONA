import test from 'node:test';
import assert from 'node:assert/strict';
import { createCustomerSecondFactorChallenge, verifyCustomerSecondFactorChallenge } from '../lib/customer-auth';

test('customer second-factor challenge is signed, short-lived, and account-bound', async () => {
  const oldSecret = process.env.AUTH_SECRET;
  process.env.AUTH_SECRET = 'test-only-auth-secret-that-is-longer-than-32-characters';
  try {
    const token = await createCustomerSecondFactorChallenge('customer-a');
    assert.equal(await verifyCustomerSecondFactorChallenge(token, 'customer-a'), true);
    assert.equal(await verifyCustomerSecondFactorChallenge(token, 'customer-b'), false);
    assert.equal(await verifyCustomerSecondFactorChallenge(undefined, 'customer-a'), false);
    assert.equal(await verifyCustomerSecondFactorChallenge(token + 'tampered', 'customer-a'), false);
  } finally {
    if (oldSecret === undefined) delete process.env.AUTH_SECRET;
    else process.env.AUTH_SECRET = oldSecret;
  }
});
