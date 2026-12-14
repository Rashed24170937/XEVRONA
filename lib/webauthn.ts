import type { Prisma } from '@prisma/client';
import { prisma } from '@/lib/prisma';

export type StaffPortal = 'admin' | 'super';
export type WebAuthnPurpose = 'REGISTRATION' | 'AUTHENTICATION' | 'STEP_UP';

export function portalToDb(portal: StaffPortal) {
  return portal === 'super' ? 'SUPER' as const : 'ADMIN' as const;
}

export function getWebAuthnConfig() {
  const developmentOrigin = process.env.NODE_ENV === 'production' ? 'https://xevrona.shop' : 'http://localhost:3000';
  const configuredOrigin = process.env.WEBAUTHN_ORIGIN || process.env.NEXT_PUBLIC_SITE_URL || developmentOrigin;
  const originUrl = new URL(configuredOrigin);
  const rpID = process.env.WEBAUTHN_RP_ID || originUrl.hostname;

  if (process.env.NODE_ENV === 'production' && originUrl.protocol !== 'https:') {
    throw new Error('WebAuthn production origin must use HTTPS');
  }
  if (originUrl.hostname !== rpID && !originUrl.hostname.endsWith(`.${rpID}`)) {
    throw new Error('WebAuthn origin host must match the configured RP ID');
  }

  return { rpID, origin: originUrl.origin, rpName: 'XEVRONA' };
}

export async function createWebAuthnChallenge(input: {
  staffId: string;
  portal: StaffPortal;
  purpose: WebAuthnPurpose;
  challenge: string;
}) {
  const now = new Date();
  await prisma.staffWebAuthnChallenge.deleteMany({
    where: { expiresAt: { lt: now } },
  });
  await prisma.staffWebAuthnChallenge.updateMany({
    where: {
      staffId: input.staffId,
      portal: portalToDb(input.portal),
      purpose: input.purpose,
      usedAt: null,
    },
    data: { usedAt: now },
  });
  return prisma.staffWebAuthnChallenge.create({
    data: {
      staffId: input.staffId,
      portal: portalToDb(input.portal),
      purpose: input.purpose,
      challenge: input.challenge,
      expiresAt: new Date(now.getTime() + 5 * 60 * 1000),
    },
  });
}

export async function recordChallengeFailure(id: string) {
  await prisma.staffWebAuthnChallenge.updateMany({
    where: { id, usedAt: null, expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
    data: { attempts: { increment: 1 } },
  });
}

export async function consumeWebAuthnChallenge(
  tx: Prisma.TransactionClient,
  input: { id: string; staffId: string; portal: StaffPortal; purpose: WebAuthnPurpose },
) {
  return tx.staffWebAuthnChallenge.updateMany({
    where: {
      id: input.id,
      staffId: input.staffId,
      portal: portalToDb(input.portal),
      purpose: input.purpose,
      usedAt: null,
      expiresAt: { gt: new Date() },
      attempts: { lt: 5 },
    },
    data: { usedAt: new Date() },
  });
}
