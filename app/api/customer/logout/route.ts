import { NextResponse } from 'next/server';
import { clearCustomerSession } from '@/lib/customer-auth';

const PUBLIC_SITE_ORIGIN = 'https://xevrona.shop';

export async function POST() {
  await clearCustomerSession();

  // Do not derive the redirect origin from req.url: behind Render's proxy
  // that can resolve to an internal address such as localhost:1000.
  return NextResponse.redirect(new URL('/login', PUBLIC_SITE_ORIGIN), 303);
}
