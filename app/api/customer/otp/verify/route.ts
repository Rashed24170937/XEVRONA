import { NextResponse } from 'next/server';
import crypto from 'crypto';
import { cookies } from 'next/headers';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { createCustomerChallenge, createCustomerSession, customerCodeHash, getCustomerChallengeId, normalizeEmail } from '@/lib/customer-auth';
import { mailLayout, sendMail } from '@/lib/mail';

const schema = z.object({
  email: z.string().email(),
  code: z.string().regex(/^\d{6}$/),
  name: z.string().trim().min(1).max(80).optional(),
});

export async function POST(req: Request) {
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json({ error: 'Enter the 6-digit code' }, { status: 400 });
  }

  const email = normalizeEmail(parsed.data.email);
  const otp = await prisma.customerOtpCode.findFirst({
    where: { email, used: false, expiresAt: { gt: new Date() } },
    orderBy: { createdAt: 'desc' },
  });
  if (!otp || otp.attempts >= 5) {
    return NextResponse.json({ error: 'Code expired. Request a new one.' }, { status: 401 });
  }

  const suppliedHash = Buffer.from(customerCodeHash(email, parsed.data.code));
  const storedHash = Buffer.from(otp.codeHash);
  const valid = suppliedHash.length === storedHash.length && crypto.timingSafeEqual(suppliedHash, storedHash);

  if (!valid) {
    // Conditional update prevents concurrent requests from exceeding the attempt limit.
    await prisma.customerOtpCode.updateMany({
      where: { id: otp.id, used: false, expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
      data: { attempts: { increment: 1 } },
    });
    return NextResponse.json({ error: 'Incorrect code' }, { status: 401 });
  }

  // Consume atomically so a replayed/concurrent request cannot create another session.
  const consumed = await prisma.customerOtpCode.updateMany({
    where: { id: otp.id, used: false, expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
    data: { used: true },
  });
  if (consumed.count !== 1) {
    return NextResponse.json({ error: 'Code expired. Request a new one.' }, { status: 401 });
  }

  const existingCustomer = await prisma.customer.findUnique({
    where: { email },
    select: { id: true },
  });
  const customer = await prisma.customer.upsert({
    where: { email },
    create: { email, name: parsed.data.name || email.split('@')[0] },
    update: parsed.data.name ? { name: parsed.data.name } : {},
  });

  const jar = await cookies();
  const challenge = jar.get('xv_customer_2fa')?.value;
  const challengeCustomerId = await getCustomerChallengeId(challenge);
  if (customer.twoFactorEnabled && challengeCustomerId !== customer.id) {
    const code = String(crypto.randomInt(100000, 1000000));
    await prisma.customerOtpCode.updateMany({
      where: { email, used: false },
      data: { used: true },
    });
    await prisma.customerOtpCode.create({
      data: { email, codeHash: customerCodeHash(email, code), expiresAt: new Date(Date.now() + 5 * 60 * 1000) },
    });

    try {
      await sendMail({
        to: email,
        subject: 'Your XEVRONA second-step verification code',
        html: mailLayout('Additional sign-in verification', `<p>Enter this second code to finish signing in:</p><p style="font-size:34px;letter-spacing:10px;font-weight:700;background:#efeee9;padding:14px 18px;display:inline-block">${code}</p><p>This code expires in 5 minutes. Do not share it.</p>`),
      });
    } catch (error) {
      console.error('2FA mail failed', error);
      return NextResponse.json({ error: 'Could not send second verification code.' }, { status: 503 });
    }

    const response = NextResponse.json({ ok: true, secondFactorRequired: true });
    response.cookies.set('xv_customer_2fa', await createCustomerChallenge(customer.id), {
      httpOnly: true,
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'lax',
      path: '/',
      maxAge: 300,
    });
    return response;
  }

  jar.delete('xv_customer_2fa');
  await createCustomerSession(customer.id);
  await prisma.customerAccountLog.create({
    data: {
      customerId: customer.id,
      event: existingCustomer ? 'SIGN_IN' : 'ACCOUNT_CREATED',
      detail: existingCustomer ? 'Email OTP sign-in' : 'Customer account created and activated by email OTP',
      phone: customer.phone,
    },
  });
  return NextResponse.json({ ok: true, redirect: '/' });
}
