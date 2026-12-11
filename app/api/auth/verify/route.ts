import { NextResponse } from 'next/server';
import { z } from 'zod';
import { verifyLoginCode } from '@/lib/otp';
import { createStaffSession } from '@/lib/auth';
import { audit } from '@/lib/audit';

const schema = z.object({ email: z.string().email(), code: z.string().regex(/^\d{6}$/), portal: z.enum(['admin', 'super']) });

export async function POST(req: Request) {
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter the 6-digit code' }, { status: 400 });

  const staff = await verifyLoginCode(parsed.data.email, parsed.data.code, parsed.data.portal);
  if (!staff) return NextResponse.json({ error: 'Wrong or expired code' }, { status: 401 });

  await createStaffSession(staff.id);
  await audit(staff.email, 'Login', parsed.data.portal === 'super' ? 'Super panel' : 'Admin Panel');
  return NextResponse.json({ ok: true, redirect: parsed.data.portal === 'super' ? '/super' : '/admin' });
}
