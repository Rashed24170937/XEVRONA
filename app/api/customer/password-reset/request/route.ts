import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { customerCodeHash, normalizeEmail } from '@/lib/customer-auth';
import { mailLayout, sendMail } from '@/lib/mail';

const schema = z.object({ email: z.string().trim().email().max(254) });
export async function POST(req: Request) {
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter a valid email address.' }, { status: 400 });
  const email = normalizeEmail(parsed.data.email);
  const customer = await prisma.customer.findUnique({ where: { email }, select: { id: true } });
  // Always return the same response for known and unknown addresses.
  if (customer) {
    const recent = await prisma.customerOtpCode.count({ where: { email, createdAt: { gt: new Date(Date.now() - 10 * 60 * 1000) } } });
    if (recent >= 3) return NextResponse.json({ error: 'Too many codes requested. Try again in 10 minutes.' }, { status: 429 });
    const code = String(crypto.randomInt(100000, 1000000));
    await prisma.customerOtpCode.updateMany({ where: { email, used: false }, data: { used: true } });
    await prisma.customerOtpCode.create({ data: { email, codeHash: customerCodeHash(email, 'reset:' + code), expiresAt: new Date(Date.now() + 10 * 60 * 1000) } });
    try {
      await sendMail({ to: email, subject: 'Reset your XEVRONA password', html: mailLayout('Password reset verification', `<p>Enter this code to reset your XEVRONA password:</p><p style="font-size:34px;letter-spacing:10px;font-weight:700;background:#efeee9;padding:14px 18px;display:inline-block">${code}</p><p>This code expires in 10 minutes. If you did not request this, ignore this email.</p>`) });
    } catch (error) {
      await prisma.customerOtpCode.updateMany({ where: { email, codeHash: customerCodeHash(email, 'reset:' + code), used: false }, data: { used: true } });
      console.error('Customer password reset email failed', error);
      return NextResponse.json({ error: 'Could not send the verification email. Please try again later.' }, { status: 503 });
    }
  }
  return NextResponse.json({ ok: true, message: 'If an account exists, a verification code has been sent.' });
}
