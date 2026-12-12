import { NextResponse } from 'next/server';
import { clearCustomerSession } from '@/lib/customer-auth';
export async function POST(req: Request) {
  await clearCustomerSession();
  return NextResponse.redirect(new URL('/login', req.url), 303);
}
