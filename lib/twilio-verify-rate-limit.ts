import crypto from 'crypto';

export const TWILIO_PHONE_RATE_LIMIT_NAME = 'xevrona_phone_number';

export function createTwilioPhoneRateLimitKey(phone: string, secret: string) {
  if (secret.length < 32) {
    throw new Error('AUTH_SECRET must contain at least 32 characters');
  }

  return crypto
    .createHmac('sha256', secret)
    .update(`xevrona:twilio-verify:phone:${phone}`)
    .digest('hex');
}
