import { SignJWT, importPKCS8 } from 'jose';
import { prisma } from './prisma';

const TOKEN_URL = 'https://oauth2.googleapis.com/token';
const FCM_SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';

type ServiceAccount = {
  project_id?: string;
  client_email?: string;
  private_key?: string;
};

type AccessTokenCache = { value: string; expiresAt: number };
let accessTokenCache: AccessTokenCache | null = null;

function readServiceAccount(): ServiceAccount | null {
  const raw = process.env.FIREBASE_ADMIN_SERVICE_ACCOUNT;
  if (!raw) return null;
  try {
    const value = JSON.parse(raw) as ServiceAccount;
    if (!value.project_id || !value.client_email || !value.private_key) return null;
    return value;
  } catch {
    return null;
  }
}

async function getAccessToken(account: ServiceAccount): Promise<string | null> {
  if (accessTokenCache && accessTokenCache.expiresAt > Date.now() + 60_000) {
    return accessTokenCache.value;
  }
  try {
    const key = await importPKCS8(account.private_key!.replace(/\\n/g, '\n'), 'RS256');
    const assertion = await new SignJWT({ scope: FCM_SCOPE })
      .setProtectedHeader({ alg: 'RS256', typ: 'JWT' })
      .setIssuer(account.client_email!)
      .setSubject(account.client_email!)
      .setAudience(TOKEN_URL)
      .setIssuedAt()
      .setExpirationTime('1h')
      .sign(key);
    const response = await fetch(TOKEN_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
        assertion,
      }),
      cache: 'no-store',
    });
    if (!response.ok) return null;
    const payload = await response.json() as { access_token?: string; expires_in?: number };
    if (!payload.access_token) return null;
    accessTokenCache = {
      value: payload.access_token,
      expiresAt: Date.now() + Math.max(60, payload.expires_in ?? 3600) * 1000,
    };
    return payload.access_token;
  } catch {
    return null;
  }
}

async function sendToTokens(
  tokens: Array<{ id: string; token: string }>,
  title: string,
  body: string,
  data: Record<string, string>,
) {
  if (tokens.length === 0) return;
  const account = readServiceAccount();
  if (!account) return;
  const accessToken = await getAccessToken(account);
  if (!accessToken) return;

  const endpoint = `https://fcm.googleapis.com/v1/projects/${encodeURIComponent(account.project_id!)}/messages:send`;
  await Promise.all(tokens.map(async ({ id, token }) => {
    try {
      const response = await fetch(endpoint, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${accessToken}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          message: {
            token,
            notification: { title, body },
            data,
            android: { priority: 'high', notification: { channel_id: 'xevrona_orders' } },
            apns: { payload: { aps: { sound: 'default' } } },
          },
        }),
        cache: 'no-store',
      });
      if (response.ok) return;
      const payload = await response.json().catch(() => null) as {
        error?: { details?: Array<{ errorCode?: string }> };
      } | null;
      const unregistered = payload?.error?.details?.some(
        (detail) => detail.errorCode === 'UNREGISTERED',
      );
      if (unregistered) {
        await prisma.mobilePushToken.deleteMany({ where: { id } });
      }
    } catch {
      // Push delivery must never interrupt order creation or fulfillment.
    }
  }));
}

export async function sendMobilePushToCustomer(
  customerId: string,
  title: string,
  body: string,
  data: Record<string, string>,
) {
  try {
    const tokens = await prisma.mobilePushToken.findMany({
      where: { customerId },
      select: { id: true, token: true },
    });
    await sendToTokens(tokens, title, body, data);
  } catch {
    // Push delivery is best-effort and must not affect customer workflows.
  }
}

export async function sendMobilePushToStaff(
  title: string,
  body: string,
  data: Record<string, string>,
) {
  try {
    const tokens = await prisma.mobilePushToken.findMany({
      where: { staffId: { not: null } },
      select: { id: true, token: true },
    });
    await sendToTokens(tokens, title, body, data);
  } catch {
    // Push delivery is best-effort and must not affect staff workflows.
  }
}
