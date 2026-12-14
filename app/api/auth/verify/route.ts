import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { verifyLoginCode } from '@/lib/otp';
import { createStaffSession } from '@/lib/auth';
import { audit } from '@/lib/audit';

const schema = z.object({
  email: z.string().email(),
  code: z.string().regex(/^\d{6}$/),
  portal: z.enum(['admin', 'super']),
});

export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const p = schema.safeParse(await req.json().catch(() => null));
  if (!p.success) return NextResponse.json({ error: 'Enter the 6-digit code' }, { status: 400 });

  const staff = await verifyLoginCode(p.data.email, p.data.code, p.data.portal);
  if (!staff) return NextResponse.json({ error: 'Wrong or expired code' }, { status: 401 });

  await createStaffSession(staff.id);
  const redirect = p.data.portal === 'super' ? '/super' : '/admin';
  await audit(staff.email, 'Login', p.data.portal === 'super' ? 'Super Admin Panel' : 'Admin Panel');
  return NextResponse.json({ ok: true, redirect });
}
