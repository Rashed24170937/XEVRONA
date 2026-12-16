import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { customerCodeHash, normalizeEmail } from '@/lib/customer-auth';
import { mailLayout, sendMail } from '@/lib/mail';

const schema = z.object({
  name: z.string().trim().min(1).max(80),
  email: z.string().trim().email().max(254),
  password: z.string().min(6).max(15),
});
export async function POST(req: Request) {
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter your name, a valid email, and a 6–15 character password.' }, { status: 400 });
  const email = normalizeEmail(parsed.data.email);
  const existing = await prisma.customer.findUnique({ where: { email }, select: { passwordHash: true } });
  if (existing?.passwordHash) return NextResponse.json({ error: 'An account already exists for this email. Please sign in.' }, { status: 409 });
  const recent = await prisma.customerOtpCode.count({ where: { email, createdAt: { gt: new Date(Date.now() - 10 * 60 * 1000) } } });
  if (recent >= 3) return NextResponse.json({ error: 'Too many codes requested. Try again in 10 minutes.' }, { status: 429 });
  const code = String(crypto.randomInt(100000, 1000000));
  await prisma.customerOtpCode.updateMany({ where: { email, used: false }, data: { used: true } });
  await prisma.customerOtpCode.create({ data: { email, codeHash: customerCodeHash(email, 'register:' + code), expiresAt: new Date(Date.now() + 10 * 60 * 1000) } });
  try {
    await sendMail({ to: email, subject: 'Verify your XEVRONA account', html: mailLayout('Verify your new account', `<p>Enter this code to create your XEVRONA account:</p><p style="font-size:34px;letter-spacing:10px;font-weight:700;background:#efeee9;padding:14px 18px;display:inline-block">${code}</p><p>This code expires in 10 minutes. Do not share it.</p>`) });
  } catch (error) {
    await prisma.customerOtpCode.updateMany({ where: { email, codeHash: customerCodeHash(email, 'register:' + code), used: false }, data: { used: true } });
    console.error('Customer registration verification email failed', error);
    return NextResponse.json({ error: 'Could not send the verification email. Please try again later.' }, { status: 503 });
  }
  return NextResponse.json({ ok: true, email });
}
