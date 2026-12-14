import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { generateRegistrationOptions } from '@simplewebauthn/server';
import { getStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { createWebAuthnChallenge, getWebAuthnConfig } from '@/lib/webauthn';

const schema = z.object({ portal: z.enum(['admin', 'super']) });

export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please log in again.' }, { status: 401 });

  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Invalid portal.' }, { status: 400 });
  const portal = parsed.data.portal;
  if (portal === 'super' && staff.role !== 'SUPER_ADMIN') {
    return NextResponse.json({ error: 'Not authorised.' }, { status: 403 });
  }
  if (!staff.lastLoginAt || Date.now() - staff.lastLoginAt.getTime() > 10 * 60 * 1000) {
    return NextResponse.json({ error: 'For security, sign in again before adding a passkey.' }, { status: 403 });
  }

  const { rpID, rpName } = getWebAuthnConfig();
  const existing = await prisma.staffPasskey.findMany({
    where: { staffId: staff.id },
    select: { credentialId: true, transports: true },
  });
  const options = await generateRegistrationOptions({
    rpName,
    rpID,
    userID: new TextEncoder().encode(staff.id),
    userName: staff.email,
    userDisplayName: staff.name || staff.email,
    timeout: 60_000,
    attestationType: 'none',
    supportedAlgorithmIDs: [-7, -257],
    authenticatorSelection: {
      residentKey: 'required',
      userVerification: 'required',
    },
    excludeCredentials: existing.map((key) => ({
      id: key.credentialId,
      transports: key.transports,
    })),
  });

  await createWebAuthnChallenge({
    staffId: staff.id,
    portal,
    purpose: 'REGISTRATION',
    challenge: options.challenge,
  });
  return NextResponse.json(options);
}
