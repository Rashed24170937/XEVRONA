import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { getCustomer, customerCodeHash, normalizeEmail } from '@/lib/customer-auth';
import { prisma } from '@/lib/prisma';
import { mailLayout, sendMail } from '@/lib/mail';

const schema = z.object({ email: z.string().email().max(254) });

export async function POST(req: Request) {
  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });

  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter a valid email address.' }, { status: 400 });

  const email = normalizeEmail(parsed.data.email);
  const otpKey = `email-change:${customer.id}:${email}`;
  if (email === customer.email.toLowerCase()) {
    return NextResponse.json({ error: 'This is already your current email.' }, { status: 400 });
  }
  if (await prisma.customer.findUnique({ where: { email }, select: { id: true } })) {
    return NextResponse.json({ error: 'This email is already in use.' }, { status: 409 });
  }

  const recent = await prisma.customerOtpCode.count({
    where: { email: otpKey, createdAt: { gt: new Date(Date.now() - 10 * 60 * 1000) } },
  });
  if (recent >= 3) {
    return NextResponse.json({ error: 'Too many codes requested. Try again in 10 minutes.' }, { status: 429 });
  }

  const code = String(crypto.randomInt(100000, 1000000));
  await prisma.customerOtpCode.updateMany({ where: { email: otpKey, used: false }, data: { used: true } });
  await prisma.customerOtpCode.create({
    data: {
      email: otpKey,
      codeHash: customerCodeHash(otpKey, code),
      expiresAt: new Date(Date.now() + 10 * 60 * 1000),
    },
  });

  try {
    await sendMail({
      to: email,
      subject: 'Verify your new XEVRONA email address',
      html: mailLayout('Confirm your new email', `<p>Use this code to change the email address on your XEVRONA account:</p><p style="font-size:34px;letter-spacing:10px;font-weight:700;background:#efeee9;padding:14px 18px;display:inline-block">${code}</p><p style="color:#777">Valid for 10 minutes. Do not share this code.</p>`),
    });
  } catch (error) {
    await prisma.customerOtpCode.updateMany({
      where: { email: otpKey, codeHash: customerCodeHash(otpKey, code), used: false },
      data: { used: true },
    });
    console.error('Customer email-change OTP failed', error);
    return NextResponse.json({ error: 'Could not send the verification code. Please try again later.' }, { status: 503 });
  }

  return NextResponse.json({ ok: true });
}
