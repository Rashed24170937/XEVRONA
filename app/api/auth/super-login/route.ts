import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { verifyPassword } from '@/lib/password';
import { createStaffSession } from '@/lib/auth';
import { audit } from '@/lib/audit';

const schema = z.object({
  email: z.string().email(),
  password: z.string().min(1).max(128),
});

export async function POST(req: Request) {
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter a valid email and password' }, { status: 400 });

  const email = parsed.data.email.trim().toLowerCase();
  const recentFailures = await prisma.auditLog.count({
    where: {
      actor: email,
      action: 'Super Admin login failed',
      createdAt: { gt: new Date(Date.now() - 15 * 60 * 1000) },
    },
  });
  if (recentFailures >= 5) {
    return NextResponse.json({ error: 'Too many failed attempts. Please try again in 15 minutes.' }, { status: 429 });
  }

  const staff = await prisma.staff.findUnique({ where: { email } });
  if (!staff || !staff.active || staff.role !== 'SUPER_ADMIN' || !staff.passwordHash || !(await verifyPassword(parsed.data.password, staff.passwordHash))) {
    await audit(email, 'Super Admin login failed');
    return NextResponse.json({ error: 'Invalid email or password' }, { status: 401 });
  }

  await prisma.staff.update({ where: { id: staff.id }, data: { lastLoginAt: new Date() } });
  await createStaffSession(staff.id);
  await audit(staff.email, 'Super Admin login');
  return NextResponse.json({ ok: true, redirect: '/super' });
}
