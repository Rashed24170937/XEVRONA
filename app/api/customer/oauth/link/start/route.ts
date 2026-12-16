import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { getCustomer } from '@/lib/customer-auth';
import { prisma } from '@/lib/prisma';

const schema = z.object({
  provider: z.enum(['google', 'facebook']),
  appState: z.string().regex(/^[A-Za-z0-9_-]{32,128}$/),
  codeChallenge: z.string().regex(/^[A-Za-z0-9_-]{43}$/),
});
const sha256 = (value: string) => crypto.createHash('sha256').update(value).digest('hex');

export async function POST(req: Request) {
  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Please sign in before linking an account.' }, { status: 401 });

  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Invalid account-link request.' }, { status: 400 });
  const { provider } = parsed.data;
  const current = await prisma.customer.findUnique({
    where: { id: customer.id },
    select: { googleId: true, facebookId: true },
  });
  if (!current) return NextResponse.json({ error: 'Customer account was not found.' }, { status: 404 });
  if (provider === 'google' ? current.googleId : current.facebookId) {
    return NextResponse.json({ error: 'This provider is already linked to your account.' }, { status: 409 });
  }

  const recent = await prisma.mobileOAuthLinkIntent.count({
    where: { customerId: customer.id, createdAt: { gt: new Date(Date.now() - 10 * 60 * 1000) } },
  });
  if (recent >= 5) return NextResponse.json({ error: 'Too many account-link attempts. Please try again later.' }, { status: 429 });

  const token = crypto.randomBytes(32).toString('base64url');
  await prisma.mobileOAuthLinkIntent.create({
    data: {
      tokenHash: sha256(token),
      customerId: customer.id,
      provider,
      expiresAt: new Date(Date.now() + 10 * 60 * 1000),
    },
  });
  return NextResponse.json({ linkToken: token });
}
