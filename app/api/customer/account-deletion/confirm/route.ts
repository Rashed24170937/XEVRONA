import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { customerCodeHash, getCustomer, normalizeEmail } from '@/lib/customer-auth';

export const dynamic = 'force-dynamic';

const schema = z.object({ code: z.string().regex(/^\\d{6}$/) });

export async function POST(req: Request) {
  const customer = await getCustomer();
  if (!customer) {
    return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  }

  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json({ error: 'Enter the 6-digit verification code.' }, { status: 400 });
  }

  const challenge = await prisma.customerAccountDeletionChallenge.findFirst({
    where: {
      customerId: customer.id,
      used: false,
      expiresAt: { gt: new Date() },
      attempts: { lt: 5 },
    },
    orderBy: { createdAt: 'desc' },
  });
  if (!challenge) {
    return NextResponse.json({ error: 'Code expired. Request a new one.' }, { status: 401 });
  }

  const supplied = Buffer.from(customerCodeHash(customer.email, parsed.data.code));
  const stored = Buffer.from(challenge.codeHash);
  const valid = supplied.length === stored.length && crypto.timingSafeEqual(supplied, stored);
  if (!valid) {
    await prisma.customerAccountDeletionChallenge.updateMany({
      where: { id: challenge.id, used: false, expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
      data: { attempts: { increment: 1 } },
    });
    return NextResponse.json({ error: 'Incorrect code.' }, { status: 401 });
  }

  const consumed = await prisma.customerAccountDeletionChallenge.updateMany({
    where: { id: challenge.id, used: false, expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
    data: { used: true },
  });
  if (consumed.count !== 1) {
    return NextResponse.json({ error: 'Code expired. Request a new one.' }, { status: 401 });
  }

  try {
    await prisma.$transaction(async (tx) => {
      const orderOwner = {
        email: { equals: normalizeEmail(customer.email), mode: 'insensitive' as const },
      };
      // Keep the minimum delivery details on open orders so account deletion
      // cannot interrupt an order already being fulfilled.
      await tx.order.updateMany({
        where: {
          ...orderOwner,
          status: { in: ['DELIVERED', 'CANCELLED', 'RETURNED'] },
        },
        data: {
          name: 'Deleted customer',
          phone: 'REDACTED',
          address: 'REDACTED',
          district: 'REDACTED',
          note: null,
        },
      });
      // Keep accounting/order line items, but detach every order from the deleted
      // account and remove payment sender contact details.
      await tx.order.updateMany({
        where: orderOwner,
        data: { email: null, senderNumber: null },
      });
      await tx.customer.delete({ where: { id: customer.id } });
    });
  } catch (error) {
    console.error('Customer account deletion failed', error);
    return NextResponse.json({ error: 'We could not complete account deletion. Please contact support.' }, { status: 500 });
  }

  const response = NextResponse.json({ ok: true, deleted: true });
  response.cookies.set('xv_customer', '', {
    httpOnly: true,
    secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax',
    path: '/',
    maxAge: 0,
  });
  response.cookies.set('xv_customer_2fa', '', {
    httpOnly: true,
    secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax',
    path: '/',
    maxAge: 0,
  });
  return response;
}
