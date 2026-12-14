import test from 'node:test';
import assert from 'node:assert/strict';
import { isTrustedSameOrigin } from '../lib/request-security';

test('auth mutation accepts the configured exact origin', () => {
  const oldNodeEnv = process.env.NODE_ENV;
  const oldSiteUrl = process.env.NEXT_PUBLIC_SITE_URL;
  const oldWebAuthnOrigin = process.env.WEBAUTHN_ORIGIN;
  process.env.NODE_ENV = 'production';
  process.env.NEXT_PUBLIC_SITE_URL = 'https://xevrona.shop';
  process.env.WEBAUTHN_ORIGIN = 'https://xevrona.shop';

  try {
    assert.equal(isTrustedSameOrigin(new Request('https://xevrona.shop/api/auth/password', {
      method: 'POST',
      headers: { origin: 'https://xevrona.shop' },
    })), true);
  } finally {
    if (oldNodeEnv === undefined) delete process.env.NODE_ENV; else process.env.NODE_ENV = oldNodeEnv;
    if (oldSiteUrl === undefined) delete process.env.NEXT_PUBLIC_SITE_URL; else process.env.NEXT_PUBLIC_SITE_URL = oldSiteUrl;
    if (oldWebAuthnOrigin === undefined) delete process.env.WEBAUTHN_ORIGIN; else process.env.WEBAUTHN_ORIGIN = oldWebAuthnOrigin;
  }
});

test('auth mutation rejects missing and foreign origins in production', () => {
  const oldNodeEnv = process.env.NODE_ENV;
  const oldSiteUrl = process.env.NEXT_PUBLIC_SITE_URL;
  const oldWebAuthnOrigin = process.env.WEBAUTHN_ORIGIN;
  process.env.NODE_ENV = 'production';
  process.env.NEXT_PUBLIC_SITE_URL = 'https://xevrona.shop';
  process.env.WEBAUTHN_ORIGIN = 'https://xevrona.shop';

  try {
    assert.equal(isTrustedSameOrigin(new Request('https://xevrona.shop/api/auth/password', { method: 'POST' })), false);
    assert.equal(isTrustedSameOrigin(new Request('https://xevrona.shop/api/auth/password', {
      method: 'POST',
      headers: { origin: 'https://evil.example' },
    })), false);
    assert.equal(isTrustedSameOrigin(new Request('https://xevrona.shop/api/auth/password', {
      method: 'POST',
      headers: { origin: 'https://sub.xevrona.shop' },
    })), false);
  } finally {
    if (oldNodeEnv === undefined) delete process.env.NODE_ENV; else process.env.NODE_ENV = oldNodeEnv;
    if (oldSiteUrl === undefined) delete process.env.NEXT_PUBLIC_SITE_URL; else process.env.NEXT_PUBLIC_SITE_URL = oldSiteUrl;
    if (oldWebAuthnOrigin === undefined) delete process.env.WEBAUTHN_ORIGIN; else process.env.WEBAUTHN_ORIGIN = oldWebAuthnOrigin;
  }
});

test('localhost is accepted only outside production', () => {
  const oldNodeEnv = process.env.NODE_ENV;
  const oldSiteUrl = process.env.NEXT_PUBLIC_SITE_URL;
  const oldWebAuthnOrigin = process.env.WEBAUTHN_ORIGIN;
  process.env.NEXT_PUBLIC_SITE_URL = 'https://xevrona.shop';
  process.env.WEBAUTHN_ORIGIN = 'https://xevrona.shop';

  try {
    process.env.NODE_ENV = 'development';
    assert.equal(isTrustedSameOrigin(new Request('http://localhost:3000/api/auth/password', {
      method: 'POST',
      headers: { origin: 'http://localhost:3000' },
    })), true);
    process.env.NODE_ENV = 'production';
    assert.equal(isTrustedSameOrigin(new Request('https://xevrona.shop/api/auth/password', {
      method: 'POST',
      headers: { origin: 'http://localhost:3000' },
    })), false);
  } finally {
    if (oldNodeEnv === undefined) delete process.env.NODE_ENV; else process.env.NODE_ENV = oldNodeEnv;
    if (oldSiteUrl === undefined) delete process.env.NEXT_PUBLIC_SITE_URL; else process.env.NEXT_PUBLIC_SITE_URL = oldSiteUrl;
    if (oldWebAuthnOrigin === undefined) delete process.env.WEBAUTHN_ORIGIN; else process.env.WEBAUTHN_ORIGIN = oldWebAuthnOrigin;
  }
});
