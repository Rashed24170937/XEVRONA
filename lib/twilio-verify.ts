import { createTwilioPhoneRateLimitKey, TWILIO_PHONE_RATE_LIMIT_NAME } from './twilio-verify-rate-limit';

const credentials = () => {
  const accountSid = process.env.TWILIO_ACCOUNT_SID;
  const authToken = process.env.TWILIO_AUTH_TOKEN;
  const serviceSid = process.env.TWILIO_VERIFY_SERVICE_SID;
  const secret = process.env.AUTH_SECRET;
  if (!accountSid || !authToken || !serviceSid) throw new Error('Twilio Verify is not configured');
  if (!secret || secret.length < 32) throw new Error('AUTH_SECRET is not configured securely');
  return { accountSid, authToken, serviceSid, secret };
};

async function twilioRequest(path: string, body: URLSearchParams) {
  const { accountSid, authToken, serviceSid } = credentials();
  const auth = Buffer.from(`${accountSid}:${authToken}`).toString('base64');
  const response = await fetch(`https://verify.twilio.com/v2/Services/${serviceSid}/${path}`, {
    method: 'POST',
    headers: {
      Authorization: `Basic ${auth}`,
      'Content-Type': 'application/x-www-form-urlencoded',
    },
    body,
    cache: 'no-store',
  });
  const result = await response.json().catch(() => ({})) as { status?: string; message?: string; code?: number };
  if (!response.ok) throw new Error(`Twilio Verify request failed (${response.status}): ${result.message ?? 'Unknown error'}`);
  return result;
}

export async function startPhoneVerification(phone: string) {
  const { secret } = credentials();
  const rateLimits = {
    [TWILIO_PHONE_RATE_LIMIT_NAME]: createTwilioPhoneRateLimitKey(phone, secret),
  };
  const body = new URLSearchParams({
    To: phone,
    Channel: 'sms',
    RateLimits: JSON.stringify(rateLimits),
  });
  await twilioRequest('Verifications', body);
}

export async function checkPhoneVerification(phone: string, code: string) {
  const body = new URLSearchParams({ To: phone, Code: code });
  const result = await twilioRequest('VerificationCheck', body);
  return result.status === 'approved';
}
