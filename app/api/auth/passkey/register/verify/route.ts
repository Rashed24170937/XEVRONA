import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { verifyRegistrationResponse, type RegistrationResponseJSON } from '@simplewebauthn/server';
import { getStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { audit } from '@/lib/audit';
import { consumeWebAuthnChallenge, getWebAuthnConfig, recordChallengeFailure } from '@/lib/webauthn';

const schema = z.object({
  portal: z.enum(['admin', 'super']),
  response: z.unknown(),
  name: z.string().trim().min(1).max(60).optional(),
});

export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please log in again.' }, { status: 401 });

  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Invalid passkey response.' }, { status: 400 });
  const portal = parsed.data.portal;
  if (portal === 'super' && staff.role !== 'SUPER_ADMIN') {
    return NextResponse.json({ error: 'Not authorised.' }, { status: 403 });
  }
  if (!staff.lastLoginAt || Date.now() - staff.lastLoginAt.getTime() > 10 * 60 * 1000) {
    return NextResponse.json({ error: 'Sign in again before registering a passkey.' }, { status: 403 });
  }

  const challenge = await prisma.staffWebAuthnChallenge.findFirst({
    where: {
      staffId: staff.id,
      portal: portal === 'super' ? 'SUPER' : 'ADMIN',
      purpose: 'REGISTRATION',
      usedAt: null,
      expiresAt: { gt: new Date() },
      attempts: { lt: 5 },
    },
    orderBy: { createdAt: 'desc' },
  });
  if (!challenge) return NextResponse.json({ error: 'Registration expired. Start again.' }, { status: 401 });

  const { rpID, origin } = getWebAuthnConfig();
  let verification;
  try {
    verification = await verifyRegistrationResponse({
      response: parsed.data.response as RegistrationResponseJSON,
      expectedChallenge: challenge.challenge,
      expectedOrigin: origin,
      expectedRPID: rpID,
      requireUserVerification: true,
      supportedAlgorithmIDs: [-7, -257],
    });
  } catch {
    await recordChallengeFailure(challenge.id);
    return NextResponse.json({ error: 'Passkey verification failed.' }, { status: 401 });
  }

  if (!verification.verified || !verification.registrationInfo) {
    await recordChallengeFailure(challenge.id);
    return NextResponse.json({ error: 'Passkey verification failed.' }, { status: 401 });
  }

  const info = verification.registrationInfo;
  const credential = info.credential;
  try {
    const saved = await prisma.$transaction(async (tx) => {
      const consumed = await consumeWebAuthnChallenge(tx, {
        id: challenge.id,
        staffId: staff.id,
        portal,
        purpose: 'REGISTRATION',
      });
      if (consumed.count !== 1) return false;

      await tx.staffPasskey.create({
        data: {
          staffId: staff.id,
          credentialId: credential.id,
          publicKey: Buffer.from(credential.publicKey),
          counter: credential.counter,
          transports: credential.transports ?? [],
          deviceType: info.credentialDeviceType,
          backedUp: info.credentialBackedUp,
          name: parsed.data.name || 'Passkey',
        },
      });
      return true;
    });
    if (!saved) return NextResponse.json({ error: 'Registration expired. Start again.' }, { status: 401 });
  } catch (error) {
    console.error('Staff passkey registration failed', error);
    return NextResponse.json({ error: 'Unable to save this passkey. It may already be registered.' }, { status: 409 });
  }

  await audit(staff.email, 'Staff passkey registered', parsed.data.name || 'Passkey');
  return NextResponse.json({ ok: true });
}
