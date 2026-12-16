import crypto from 'crypto';

export const MOBILE_OAUTH_LINK_TOKEN_PATTERN = /^[A-Za-z0-9_-]{40,64}$/;
export const sha256MobileOAuthLinkToken = (token: string) =>
  crypto.createHash('sha256').update(token).digest('hex');

export function isMobileOAuthLinkIntentUsable(input: {
  provider: string;
  expectedProvider: string;
  usedAt: Date | null;
  expiresAt: Date;
  now?: Date;
}) {
  const now = input.now ?? new Date();
  return input.provider === input.expectedProvider &&
    input.usedAt === null &&
    input.expiresAt.getTime() > now.getTime();
}
