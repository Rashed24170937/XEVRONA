import { NextResponse } from 'next/server';
import { clearStaffSession } from '@/lib/auth';

export async function POST(req: Request) {
  await clearStaffSession();
  const form = await req.formData().catch(() => null);
  const portal = form?.get('portal') === 'super' ? 'super' : 'admin';
  const url = new URL(`/${portal}/login`, process.env.NEXT_PUBLIC_SITE_URL || req.url);
  return NextResponse.redirect(url, 303);
}
