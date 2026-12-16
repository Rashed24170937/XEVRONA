const credentials = () => {
  const accountSid = process.env.TWILIO_ACCOUNT_SID;
  const authToken = process.env.TWILIO_AUTH_TOKEN;
  const serviceSid = process.env.TWILIO_VERIFY_SERVICE_SID;
  if (!accountSid || !authToken || !serviceSid) throw new Error('Twilio Verify is not configured');
  return { accountSid, authToken, serviceSid };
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
  const body = new URLSearchParams({ To: phone, Channel: 'sms' });
  await twilioRequest('Verifications', body);
}

export async function checkPhoneVerification(phone: string, code: string) {
  const body = new URLSearchParams({ To: phone, Code: code });
  const result = await twilioRequest('VerificationCheck', body);
  return result.status === 'approved';
}
