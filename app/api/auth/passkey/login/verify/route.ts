import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { verifyAuthenticationResponse, type AuthenticationResponseJSON } from '@simplewebauthn/server';
import { createStaffSession } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { audit } from '@/lib/audit';
import { consumeWebAuthnChallenge, getWebAuthnConfig, recordChallengeFailure } from '@/lib/webauthn';

const schema = z.object({
  email: z.string().email().max(254),
  portal: z.enum(['admin', 'super']),
  response: z.unknown(),
});

export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Invalid passkey response.' }, { status: 400 });

  const email = parsed.data.email.trim().toLowerCase();
  const portal = parsed.data.portal;
  const staff = await prisma.staff.findUnique({ where: { email } });
  if (!staff || !staff.active || (portal === 'super' && staff.role !== 'SUPER_ADMIN')) {
    return NextResponse.json({ error: 'Passkey sign-in failed.' }, { status: 401 });
  }

  const response = parsed.data.response as AuthenticationResponseJSON;
  if (!response || typeof response.id !== 'string' || response.id.length > 1024) {
    return NextResponse.json({ error: 'Invalid passkey response.' }, { status: 400 });
  }

  const challenge = await prisma.staffWebAuthnChallenge.findFirst({
    where: {
      staffId: staff.id,
      portal: portal === 'super' ? 'SUPER' : 'ADMIN',
      purpose: 'AUTHENTICATION',
      usedAt: null,
      expiresAt: { gt: new Date() },
      attempts: { lt: 5 },
    },
    orderBy: { createdAt: 'desc' },
  });
  if (!challenge) return NextResponse.json({ error: 'Passkey request expired. Try again.' }, { status: 401 });

  const passkey = await prisma.staffPasskey.findFirst({
    where: { staffId: staff.id, credentialId: response.id },
  });
  if (!passkey) {
    await recordChallengeFailure(challenge.id);
    return NextResponse.json({ error: 'Passkey sign-in failed.' }, { status: 401 });
  }

  const { rpID, origin } = getWebAuthnConfig();
  let verification;
  try {
    verification = await verifyAuthenticationResponse({
      response,
      expectedChallenge: challenge.challenge,
      expectedOrigin: origin,
      expectedRPID: rpID,
      requireUserVerification: true,
      credential: {
        id: passkey.credentialId,
        publicKey: new Uint8Array(passkey.publicKey),
        counter: passkey.counter,
        transports: passkey.transports,
      },
    });
  } catch {
    await recordChallengeFailure(challenge.id);
    return NextResponse.json({ error: 'Passkey sign-in failed.' }, { status: 401 });
  }

  if (!verification.verified) {
    await recordChallengeFailure(challenge.id);
    return NextResponse.json({ error: 'Passkey sign-in failed.' }, { status: 401 });
  }

  const accepted = await prisma.$transaction(async (tx) => {
    const consumed = await consumeWebAuthnChallenge(tx, {
      id: challenge.id,
      staffId: staff.id,
      portal,
      purpose: 'AUTHENTICATION',
    });
    if (consumed.count !== 1) return false;

    const updated = await tx.staffPasskey.updateMany({
      where: { id: passkey.id, counter: passkey.counter },
      data: {
        counter: verification.authenticationInfo.newCounter,
        lastUsedAt: new Date(),
        deviceType: verification.authenticationInfo.credentialDeviceType,
        backedUp: verification.authenticationInfo.credentialBackedUp,
      },
    });
    if (updated.count !== 1) return false;

    await tx.staff.update({
      where: { id: staff.id },
      data: { lastLoginAt: new Date() },
    });
    return true;
  });

  if (!accepted) return NextResponse.json({ error: 'Passkey sign-in expired. Try again.' }, { status: 401 });

  await createStaffSession(staff.id);
  await audit(staff.email, 'Passkey login', portal === 'super' ? 'Super Admin Panel' : 'Admin Panel');
  return NextResponse.json({ ok: true, redirect: portal === 'super' ? '/super' : '/admin' });
}
