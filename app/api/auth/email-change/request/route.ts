import { isTrustedSameOrigin } from '@/lib/request-security';
import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { getStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { otpMail, sendMail } from '@/lib/mail';

const schema = z.object({ email: z.string().email().max(254) });
const hash = (email: string, code: string) => crypto.createHash('sha256').update(`${email}:${code}:${process.env.AUTH_SECRET}`).digest('hex');

export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please log in again.' }, { status: 401 });
  if (!staff.lastLoginAt || Date.now() - staff.lastLoginAt.getTime() > 10 * 60 * 1000) {
    return NextResponse.json({ error: 'Sign in again before changing account security settings.' }, { status: 403 });
  }
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter a valid email address.' }, { status: 400 });
  const email = parsed.data.email.trim().toLowerCase();
  if (email === staff.email.toLowerCase()) return NextResponse.json({ error: 'This is already your current email.' }, { status: 400 });
  if (await prisma.staff.findUnique({ where: { email } })) return NextResponse.json({ error: 'This email is already in use.' }, { status: 409 });
  const recent = await prisma.otpCode.count({ where: { email, createdAt: { gt: new Date(Date.now() - 10 * 60 * 1000) } } });
  if (recent >= 3) return NextResponse.json({ error: 'Too many codes requested. Try again later.' }, { status: 429 });
  const code = String(crypto.randomInt(100000, 1000000));
  await prisma.otpCode.updateMany({ where: { email, used: false }, data: { used: true } });
  await prisma.otpCode.create({ data: { email, codeHash: hash(email, code), expiresAt: new Date(Date.now() + 10 * 60 * 1000) } });
  try {
    await sendMail({ to: email, subject: 'XEVRONA email change verification', html: otpMail(code, staff.name) });
    return NextResponse.json({ ok: true });
  } catch {
    await prisma.otpCode.updateMany({ where: { email, codeHash: hash(email, code), used: false }, data: { used: true } });
    return NextResponse.json({ error: 'Unable to send verification code.' }, { status: 503 });
  }
}