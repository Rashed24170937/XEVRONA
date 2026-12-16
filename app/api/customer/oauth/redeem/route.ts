import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { createCustomerChallenge, createCustomerSessionToken } from '@/lib/customer-auth';

const schema = z.object({
  ticket: z.string().regex(/^[A-Za-z0-9_-]{40,64}$/),
  verifier: z.string().regex(/^[A-Za-z0-9._~-]{43,128}$/),
  state: z.string().regex(/^[A-Za-z0-9_-]{32,128}$/),
});
const sha256Hex = (value: string) => crypto.createHash('sha256').update(value).digest('hex');
const sha256Base64Url = (value: string) => crypto.createHash('sha256').update(value).digest('base64url');
const safeEqual = (a: string, b: string) => {
  const left = Buffer.from(a), right = Buffer.from(b);
  return left.length === right.length && crypto.timingSafeEqual(left, right);
};

export async function POST(req: Request) {
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Invalid OAuth handoff.' }, { status: 400 });

  const { ticket, verifier, state } = parsed.data;
  const row = await prisma.mobileOAuthTicket.findUnique({ where: { ticketHash: sha256Hex(ticket) } });
  if (!row || row.usedAt || row.expiresAt <= new Date()) {
    return NextResponse.json({ error: 'The sign-in link has expired. Please try again.' }, { status: 401 });
  }
  if (!safeEqual(row.appStateHash, sha256Hex(state)) || !safeEqual(row.codeChallenge, sha256Base64Url(verifier))) {
    return NextResponse.json({ error: 'OAuth security verification failed.' }, { status: 401 });
  }

  const consumed = await prisma.mobileOAuthTicket.updateMany({
    where: { id: row.id, usedAt: null, expiresAt: { gt: new Date() } },
    data: { usedAt: new Date() },
  });
  if (consumed.count !== 1) return NextResponse.json({ error: 'This sign-in link has already been used.' }, { status: 401 });

  const customer = await prisma.customer.findUnique({ where: { id: row.customerId } });
  if (!customer) return NextResponse.json({ error: 'Customer account was not found.' }, { status: 404 });

  const response = NextResponse.json({
    ok: true,
    secondFactorRequired: row.secondFactorRequired,
    email: customer.email,
  });
  const cookieOptions = {
    httpOnly: true,
    secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax' as const,
    path: '/',
    maxAge: row.secondFactorRequired ? 300 : 60 * 60 * 24 * 30,
  };
  if (row.secondFactorRequired) {
    response.cookies.set('xv_customer_2fa', await createCustomerChallenge(customer.id), cookieOptions);
  } else {
    response.cookies.set('xv_customer', await createCustomerSessionToken(customer.id), cookieOptions);
    await prisma.customerAccountLog.create({
      data: {
        customerId: customer.id,
        event: row.accountCreated ? 'ACCOUNT_CREATED' : 'SIGN_IN',
        detail: row.accountCreated ? 'Customer account created and activated with mobile OAuth' : `Mobile ${row.provider} sign-in`,
        phone: customer.phone,
      },
    });
  }
  return response;
}
