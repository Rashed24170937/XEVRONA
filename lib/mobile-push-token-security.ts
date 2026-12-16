export const MOBILE_PUSH_TOKEN_PATTERN = /^[A-Za-z0-9_:\-.]{20,4096}$/;

export function isValidMobilePushToken(value: unknown): value is string {
  return typeof value === 'string' && MOBILE_PUSH_TOKEN_PATTERN.test(value);
}

export function isMobilePushPlatform(value: unknown): value is 'android' | 'ios' {
  return value === 'android' || value === 'ios';
}
