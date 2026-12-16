import test from 'node:test';
import assert from 'node:assert/strict';
import { SignJWT } from 'jose';
import {
  createCustomerChallenge,
  createCustomerSessionToken,
  getCustomerChallengeId,
  getCustomerSessionId,
} from '../lib/customer-auth';

const secretValue = 'xevrona-ci-auth-secret-with-more-than-32-characters';
process.env.AUTH_SECRET = secretValue;
const signingKey = new TextEncoder().encode(secretValue);

function tamperSignature(token: string) {
  const [header, payload, signature] = token.split('.');
  const changedFirstCharacter = signature[0] === 'a' ? 'b' : 'a';
  return `${header}.${payload}.${changedFirstCharacter}${signature.slice(1)}`;
}

test('customer 2FA challenge is a signed token bound to the customer ID', async () => {
  const token = await createCustomerChallenge('customer-123');
  assert.equal(await getCustomerChallengeId(token), 'customer-123');
});

test('customer 2FA challenge rejects a modified signature', async () => {
  const token = await createCustomerChallenge('customer-123');
  const tampered = tamperSignature(token);
  assert.equal(await getCustomerChallengeId(tampered), null);
});

test('customer 2FA challenge rejects a token for another purpose', async () => {
  const token = await new SignJWT({ typ: 'customer' })
    .setProtectedHeader({ alg: 'HS256' })
    .setSubject('customer-123')
    .setIssuedAt()
    .setExpirationTime('10m')
    .sign(signingKey);
  assert.equal(await getCustomerChallengeId(token), null);
});

test('customer 2FA challenge rejects expired tokens and missing values', async () => {
  const expired = await new SignJWT({ typ: 'customer-2fa' })
    .setProtectedHeader({ alg: 'HS256' })
    .setSubject('customer-123')
    .setIssuedAt()
    .setExpirationTime('0s')
    .sign(signingKey);
  assert.equal(await getCustomerChallengeId(expired), null);
  assert.equal(await getCustomerChallengeId(undefined), null);
});

test('customer session token is signed and bound to the customer ID', async () => {
  const token = await createCustomerSessionToken('customer-456');
  assert.equal(await getCustomerSessionId(token), 'customer-456');
});

test('customer session rejects tampered signatures and 2FA challenge tokens', async () => {
  const session = await createCustomerSessionToken('customer-456');
  const tampered = tamperSignature(session);
  assert.equal(await getCustomerSessionId(tampered), null);

  const challenge = await createCustomerChallenge('customer-456');
  assert.equal(await getCustomerSessionId(challenge), null);
});

test('customer session rejects expired tokens and missing values', async () => {
  const expired = await new SignJWT({ typ: 'customer' })
    .setProtectedHeader({ alg: 'HS256' })
    .setSubject('customer-456')
    .setIssuedAt()
    .setExpirationTime('0s')
    .sign(signingKey);
  assert.equal(await getCustomerSessionId(expired), null);
  assert.equal(await getCustomerSessionId(undefined), null);
});
