import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { getCustomer, customerCodeHash, normalizeEmail } from '@/lib/customer-auth';
import { prisma } from '@/lib/prisma';

const schema = z.object({
  email: z.string().email().max(254),
  code: z.string().regex(/^\d{6}$/),
});

export async function POST(req: Request) {
  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });

  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json({ error: 'Enter the six-digit verification code.' }, { status: 400 });
  }

  const email = normalizeEmail(parsed.data.email);
  const otpKey = `email-change:${customer.id}:${email}`;
  if (email === customer.email.toLowerCase()) {
    return NextResponse.json({ error: 'This is already your current email.' }, { status: 400 });
  }
  if (await prisma.customer.findUnique({ where: { email }, select: { id: true } })) {
    return NextResponse.json({ error: 'This email is already in use.' }, { status: 409 });
  }

  const otp = await prisma.customerOtpCode.findFirst({
    where: { email: otpKey, used: false, expiresAt: { gt: new Date() } },
    orderBy: { createdAt: 'desc' },
  });
  if (!otp || otp.attempts >= 5) {
    return NextResponse.json({ error: 'Code is invalid or expired.' }, { status: 401 });
  }

  const supplied = Buffer.from(customerCodeHash(otpKey, parsed.data.code));
  const stored = Buffer.from(otp.codeHash);
  const valid = supplied.length === stored.length && crypto.timingSafeEqual(supplied, stored);
  if (!valid) {
    await prisma.customerOtpCode.updateMany({
      where: { id: otp.id, email: otpKey, used: false, expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
      data: { attempts: { increment: 1 } },
    });
    return NextResponse.json({ error: 'Code is invalid or expired.' }, { status: 401 });
  }

  try {
    await prisma.$transaction(async (tx) => {
      const consumed = await tx.customerOtpCode.updateMany({
        where: { id: otp.id, used: false, expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
        data: { used: true },
      });
      if (consumed.count !== 1) throw new Error('OTP_ALREADY_USED');

      await tx.customer.update({ where: { id: customer.id }, data: { email } });
      await tx.customerAccountLog.create({
        data: {
          customerId: customer.id,
          event: 'EMAIL_UPDATED',
          detail: 'Account email changed after verification',
          phone: customer.phone,
        },
      });
    });
  } catch (error) {
    if (error instanceof Error && error.message === 'OTP_ALREADY_USED') {
      return NextResponse.json({ error: 'Code is invalid or expired.' }, { status: 401 });
    }
    if (typeof error === 'object' && error !== null && 'code' in error && error.code === 'P2002') {
      return NextResponse.json({ error: 'This email is already in use.' }, { status: 409 });
    }
    console.error('Customer email change failed', error);
    return NextResponse.json({ error: 'Could not update your email. Please try again.' }, { status: 500 });
  }

  return NextResponse.json({ ok: true, email });
}
