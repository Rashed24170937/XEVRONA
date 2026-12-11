import { NextResponse } from 'next/server';
import { z } from 'zod';
import { requestLoginCode } from '@/lib/otp';

const schema = z.object({ email: z.string().email(), portal: z.enum(['admin', 'super']) });

export async function POST(req: Request) {
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter a valid email' }, { status: 400 });
  try {
    await requestLoginCode(parsed.data.email, parsed.data.portal);
    return NextResponse.json({ ok: true });
  } catch {
    return NextResponse.json({ error: 'Unable to send a login code right now. Please try again later.' }, { status: 503 });
  }
}
