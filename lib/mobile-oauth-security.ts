import crypto from 'crypto';
export const MOBILE_OAUTH_TICKET_PATTERN = /^[A-Za-z0-9_-]{40,64}$/;
export const MOBILE_OAUTH_VERIFIER_PATTERN = /^[A-Za-z0-9._~-]{43,128}$/;
export const MOBILE_OAUTH_STATE_PATTERN = /^[A-Za-z0-9_-]{32,128}$/;
export const sha256Hex = (value: string) => crypto.createHash('sha256').update(value).digest('hex');
export const sha256Base64Url = (value: string) => crypto.createHash('sha256').update(value).digest('base64url');
export function safeEqual(a: string, b: string): boolean {
  const left = Buffer.from(a), right = Buffer.from(b);
  return left.length === right.length && crypto.timingSafeEqual(left, right);
}
export function isMobileOAuthHandoffValid(input: { ticket: string; verifier: string; state: string; storedStateHash: string; storedCodeChallenge: string }) {
  if (!MOBILE_OAUTH_TICKET_PATTERN.test(input.ticket) || !MOBILE_OAUTH_VERIFIER_PATTERN.test(input.verifier) || !MOBILE_OAUTH_STATE_PATTERN.test(input.state)) return false;
  return safeEqual(input.storedStateHash, sha256Hex(input.state)) && safeEqual(input.storedCodeChallenge, sha256Base64Url(input.verifier));
}
export function isMobileOAuthTicketUsable(input: { usedAt: Date | null; expiresAt: Date; now?: Date }) {
  return input.usedAt === null && input.expiresAt.getTime() > (input.now ?? new Date()).getTime();
}