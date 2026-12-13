import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { verifyPassword } from '@/lib/password';
import { requestLoginCode } from '@/lib/otp';
import { audit } from '@/lib/audit';

const schema = z.object({
  email: z.string().email(),
  password: z.string().min(1).max(128),
  portal: z.literal('admin'),
});

const FAILURE_WINDOW_MS = 15 * 60 * 1000;
const MAX_FAILURES = 5;

export async function POST(req: Request) {
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter a valid email and password' }, { status: 400 });

  const email = parsed.data.email.trim().toLowerCase();
  const recentFailures = await prisma.auditLog.count({
    where: {
      actor: email,
      action: 'Admin login failed',
      createdAt: { gt: new Date(Date.now() - FAILURE_WINDOW_MS) },
    },
  });
  if (recentFailures >= MAX_FAILURES) {
    return NextResponse.json({ error: 'Too many failed attempts. Please try again in 15 minutes.' }, { status: 429 });
  }

  const staff = await prisma.staff.findUnique({ where: { email } });
  if (!staff || !staff.active || !staff.passwordHash || !(await verifyPassword(parsed.data.password, staff.passwordHash))) {
    await audit(email, 'Admin login failed');
    return NextResponse.json({ error: 'Invalid email or password' }, { status: 401 });
  }

  try {
    await requestLoginCode(email, 'admin');
    return NextResponse.json({ ok: true });
  } catch {
    return NextResponse.json({ error: 'Unable to send a login code right now. Please try again later.' }, { status: 503 });
  }
}
