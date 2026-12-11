import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { verifyPassword } from '@/lib/password';
import { requestLoginCode } from '@/lib/otp';

const schema = z.object({
  email: z.string().email(),
  password: z.string().max(128).optional().default(''),
  portal: z.enum(['admin', 'super']),
});

export async function POST(req: Request) {
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter a valid email and password' }, { status: 400 });

  const email = parsed.data.email.trim().toLowerCase();
  const staff = await prisma.staff.findUnique({ where: { email } });
  if (staff?.passwordHash) {
    const valid = await verifyPassword(parsed.data.password, staff.passwordHash);
    if (!valid) return NextResponse.json({ error: 'Invalid email or password' }, { status: 401 });
  }

  try {
    await requestLoginCode(email, parsed.data.portal);
    return NextResponse.json({ ok: true });
  } catch {
    return NextResponse.json({ error: 'Unable to send a login code right now. Please try again later.' }, { status: 503 });
  }
}
