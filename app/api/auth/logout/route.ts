import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { clearStaffSession } from '@/lib/auth';

export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  await clearStaffSession();
  const form = await req.formData().catch(() => null);
  const portal = form?.get('portal') === 'super' ? 'super' : 'admin';
  const loginPath = portal === 'super' ? '/superdomain/login' : '/admin/login';
  const url = new URL(loginPath, process.env.NEXT_PUBLIC_SITE_URL || req.url);
  return NextResponse.redirect(url, 303);
}
