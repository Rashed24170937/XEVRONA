import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { verifyPassword } from '@/lib/password';
import { requestLoginCode } from '@/lib/otp';

const schema = z.object({
  email: z.string().email(),
  password: z.string().min(1).max(128),
  portal: z.literal('admin'),
});

const FAILURE_WINDOW_MS = 15 * 60 * 1000;
const MAX_FAILURES = 5;

export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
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
    try {
      // Do not silently allow failed-login tracking to fail; the limiter depends on this record.
      await prisma.auditLog.create({
        data: { actor: email, action: 'Admin login failed' },
      });
    } catch (error) {
      console.error('Unable to record failed admin login attempt', error);
      return NextResponse.json({ error: 'Unable to process login right now. Please try again later.' }, { status: 503 });
    }
    return NextResponse.json({ error: 'Invalid email or password' }, { status: 401 });
  }

  try {
    await requestLoginCode(email, 'admin');
    return NextResponse.json({ ok: true });
  } catch {
    return NextResponse.json({ error: 'Unable to send a login code right now. Please try again later.' }, { status: 503 });
  }
}
