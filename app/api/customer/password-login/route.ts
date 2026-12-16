import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { createCustomerChallenge, customerCodeHash, normalizeEmail } from '@/lib/customer-auth';
import { verifyPassword } from '@/lib/password';
import { mailLayout, sendMail } from '@/lib/mail';

const schema = z.object({
  email: z.string().email().max(254),
  password: z.string().min(1).max(128),
});

export async function POST(req: Request) {
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter your email and password.' }, { status: 400 });

  const email = normalizeEmail(parsed.data.email);
  const customer = await prisma.customer.findUnique({
    where: { email },
    select: { id: true, passwordHash: true },
  });

  // Keep the response identical for unknown accounts and incorrect passwords.
  if (!customer?.passwordHash || !(await verifyPassword(parsed.data.password, customer.passwordHash))) {
    return NextResponse.json({ error: 'Email or password is incorrect.' }, { status: 401 });
  }

  const recent = await prisma.customerOtpCode.count({
    where: { email, createdAt: { gt: new Date(Date.now() - 10 * 60 * 1000) } },
  });
  if (recent >= 3) return NextResponse.json({ error: 'Too many verification requests. Try again in 10 minutes.' }, { status: 429 });

  const code = String(crypto.randomInt(100000, 1000000));
  await prisma.customerOtpCode.updateMany({ where: { email, used: false }, data: { used: true } });
  await prisma.customerOtpCode.create({
    data: { email, codeHash: customerCodeHash(email, code), expiresAt: new Date(Date.now() + 10 * 60 * 1000) },
  });

  try {
    await sendMail({
      to: email,
      subject: 'Your XEVRONA sign-in verification code',
      html: mailLayout('Verify your sign-in', `<p>Your password was accepted. Enter this code to finish signing in:</p><p style="font-size:34px;letter-spacing:10px;font-weight:700;background:#efeee9;padding:14px 18px;display:inline-block">${code}</p><p style="color:#777">Valid for 10 minutes. Do not share this code.</p>`),
    });
  } catch (error) {
    await prisma.customerOtpCode.updateMany({
      where: { email, codeHash: customerCodeHash(email, code), used: false },
      data: { used: true },
    });
    console.error('Customer password-login OTP email failed', error);
    return NextResponse.json({ error: 'Could not send the verification code. Please try again later.' }, { status: 503 });
  }

  const response = NextResponse.json({ ok: true, email });
  // The email OTP is the required second factor for this password sign-in.
  response.cookies.set('xv_customer_2fa', await createCustomerChallenge(customer.id), {
    httpOnly: true,
    secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax',
    path: '/',
    maxAge: 600,
  });
  return response;
}
