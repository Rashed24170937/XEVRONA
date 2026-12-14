import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { generateAuthenticationOptions } from '@simplewebauthn/server';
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
  if (portal === 'super' && staff.role !== 'SUPER_ADMIN') return NextResponse.json({ error: 'Super Admin access required.' }, { status: 403 });

  const passkeys = await prisma.staffPasskey.findMany({
    where: { staffId: staff.id },
    select: { credentialId: true, transports: true },
  });
  if (!passkeys.length) return NextResponse.json({ error: 'Register a passkey before using step-up verification.' }, { status: 409 });

  const { rpID } = getWebAuthnConfig();
  const options = await generateAuthenticationOptions({
    rpID,
    allowCredentials: passkeys.map((key) => ({ id: key.credentialId, transports: key.transports })),
    userVerification: 'required',
    timeout: 60_000,
  });
  await createWebAuthnChallenge({ staffId: staff.id, portal, purpose: 'STEP_UP', challenge: options.challenge });
  return NextResponse.json(options);
}
