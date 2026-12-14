import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { clearCustomerSession } from '@/lib/customer-auth';
export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  await clearCustomerSession();
  return NextResponse.redirect(new URL('/login', req.url), 303);
}
