import test from 'node:test';
import assert from 'node:assert/strict';
import { isMobileOAuthHandoffValid, isMobileOAuthTicketUsable, sha256Base64Url, sha256Hex } from '../lib/mobile-oauth-security';
const verifier = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_';
const state = 'state_0123456789_abcdefghijklmnopqrstuvwxyz';
const ticket = 'ticket_0123456789_abcdefghijklmnopqrstuvwxyz_0123456789';
function validInput() { return { ticket, verifier, state, storedStateHash: sha256Hex(state), storedCodeChallenge: sha256Base64Url(verifier) }; }
test('mobile OAuth handoff accepts matching state and PKCE verifier', () => assert.equal(isMobileOAuthHandoffValid(validInput()), true));
test('mobile OAuth handoff rejects a mismatched state', () => assert.equal(isMobileOAuthHandoffValid({ ...validInput(), state: state + 'x' }), false));
test('mobile OAuth handoff rejects an incorrect PKCE verifier', () => assert.equal(isMobileOAuthHandoffValid({ ...validInput(), verifier: verifier + 'x' }), false));
test('mobile OAuth handoff rejects malformed ticket, verifier and state', () => {
 assert.equal(isMobileOAuthHandoffValid({ ...validInput(), ticket: 'short' }), false);
 assert.equal(isMobileOAuthHandoffValid({ ...validInput(), verifier: 'short' }), false);
 assert.equal(isMobileOAuthHandoffValid({ ...validInput(), state: 'short' }), false);
});
test('ticket usability rejects expired and already-used tickets', () => {
 const now = new Date('2026-12-16T00:00:00.000Z');
 assert.equal(isMobileOAuthTicketUsable({ usedAt: null, expiresAt: new Date(now.getTime() + 1), now }), true);
 assert.equal(isMobileOAuthTicketUsable({ usedAt: null, expiresAt: now, now }), false);
 assert.equal(isMobileOAuthTicketUsable({ usedAt: new Date(now.getTime() - 1), expiresAt: new Date(now.getTime() + 1000), now }), false);
});