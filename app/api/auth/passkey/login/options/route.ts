import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { generateAuthenticationOptions } from '@simplewebauthn/server';
import { prisma } from '@/lib/prisma';
import { createWebAuthnChallenge, getWebAuthnConfig } from '@/lib/webauthn';

const schema = z.object({
  email: z.string().email().max(254),
  portal: z.enum(['admin', 'super']),
});

export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter your email to use a passkey.' }, { status: 400 });

  const email = parsed.data.email.trim().toLowerCase();
  const portal = parsed.data.portal;
  const staff = await prisma.staff.findUnique({ where: { email } });
  if (!staff || !staff.active || (portal === 'super' && staff.role !== 'SUPER_ADMIN')) {
    return NextResponse.json({ error: 'Unable to start passkey sign-in.' }, { status: 401 });
  }

  const recent = await prisma.staffWebAuthnChallenge.count({
    where: {
      staffId: staff.id,
      purpose: 'AUTHENTICATION',
      createdAt: { gt: new Date(Date.now() - 10 * 60 * 1000) },
    },
  });
  if (recent >= 5) return NextResponse.json({ error: 'Too many passkey attempts. Try again later.' }, { status: 429 });

  const passkeys = await prisma.staffPasskey.findMany({
    where: { staffId: staff.id },
    select: { credentialId: true, transports: true },
  });
  if (passkeys.length === 0) return NextResponse.json({ error: 'Unable to start passkey sign-in.' }, { status: 401 });

  const { rpID } = getWebAuthnConfig();
  const options = await generateAuthenticationOptions({
    rpID,
    allowCredentials: passkeys.map((key) => ({
      id: key.credentialId,
      transports: key.transports,
    })),
    userVerification: 'required',
    timeout: 60_000,
  });

  await createWebAuthnChallenge({
    staffId: staff.id,
    portal,
    purpose: 'AUTHENTICATION',
    challenge: options.challenge,
  });
  return NextResponse.json(options);
}
