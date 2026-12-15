import { NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';
import { clearCustomerSession, getCustomer } from '@/lib/customer-auth';

const PUBLIC_SITE_ORIGIN = 'https://xevrona.shop';

export async function POST() {
  const customer = await getCustomer();
  if (customer) {
    await prisma.customerAccountLog.create({
      data: {
        customerId: customer.id,
        event: 'SIGN_OUT',
        detail: 'Signed out',
        phone: customer.phone,
      },
    });
  }
  await clearCustomerSession();

  // Do not derive the redirect origin from req.url: behind Render's proxy
  // that can resolve to an internal address such as localhost:1000.
  return NextResponse.redirect(new URL('/login', PUBLIC_SITE_ORIGIN), 303);
}
