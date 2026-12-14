import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { getStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { audit } from '@/lib/audit';

const schema = z.object({ id: z.string().min(1), portal: z.enum(['admin', 'super']) });

export async function DELETE(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please log in again.' }, { status: 401 });
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Invalid passkey request.' }, { status: 400 });
  if (parsed.data.portal === 'super' && staff.role !== 'SUPER_ADMIN') {
    return NextResponse.json({ error: 'Not authorised.' }, { status: 403 });
  }
  if (!staff.lastLoginAt || Date.now() - staff.lastLoginAt.getTime() > 10 * 60 * 1000) {
    return NextResponse.json({ error: 'Sign in again before removing a passkey.' }, { status: 403 });
  }

  const deleted = await prisma.staffPasskey.deleteMany({
    where: { id: parsed.data.id, staffId: staff.id },
  });
  if (deleted.count !== 1) return NextResponse.json({ error: 'Passkey not found.' }, { status: 404 });
  await audit(staff.email, 'Staff passkey removed', parsed.data.id);
  return NextResponse.json({ ok: true });
}
