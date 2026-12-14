import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { createStaffSession, getStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { hashPassword, verifyPassword } from '@/lib/password';
import { audit } from '@/lib/audit';

const schema = z.object({
  currentPassword: z.string().max(128).optional().default(''),
  password: z.string().min(12).max(128),
  confirmPassword: z.string().min(12).max(128),
});

export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please log in again.' }, { status: 401 });
  if (!staff.lastLoginAt || Date.now() - staff.lastLoginAt.getTime() > 10 * 60 * 1000) {
    return NextResponse.json({ error: 'Sign in again before changing account security settings.' }, { status: 403 });
  }

  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Password must be 12–128 characters.' }, { status: 400 });
  if (parsed.data.password !== parsed.data.confirmPassword) {
    return NextResponse.json({ error: 'Passwords do not match.' }, { status: 400 });
  }
  if (staff.passwordHash && !(await verifyPassword(parsed.data.currentPassword, staff.passwordHash))) {
    return NextResponse.json({ error: 'Current password is incorrect.' }, { status: 401 });
  }

  const passwordHash = await hashPassword(parsed.data.password);
  await prisma.staff.update({
    where: { id: staff.id },
    data: { passwordHash, sessionVersion: { increment: 1 } },
  });
  // Re-issue this browser's session; all other previously issued staff sessions are now revoked.
  await createStaffSession(staff.id);
  await audit(staff.email, 'Login password updated');
  return NextResponse.json({ ok: true });
}
