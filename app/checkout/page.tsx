import type { Metadata } from 'next';
import { CheckoutForm } from '@/components/checkout-form';
import { getSettings } from '@/lib/settings';
import { sslConfigured } from '@/lib/sslcommerz';
import { getCustomer } from '@/lib/customer-auth';
import { prisma } from '@/lib/prisma';

export const metadata: Metadata = { title: 'Checkout' };

export default async function CheckoutPage() {
  const s = await getSettings();
  const customer = await getCustomer();
  const savedAddresses = customer ? await prisma.customerAddress.findMany({ where: { customerId: customer.id }, orderBy: [{ isDefault: 'desc' }, { updatedAt: 'desc' }] }) : [];
  const cfg = {
    shipInside: Number(s.shipInside) || 0,
    shipOutside: Number(s.shipOutside) || 0,
    freeShipOver: Number(s.freeShipOver) || 0,
    cod: s.codEnabled === 'true',
    ssl: s.sslEnabled === 'true' && sslConfigured(),
    bkash: s.bkashEnabled === 'true' && !!s.bkashNumber,
    bkashNumber: s.bkashNumber,
    nagad: s.nagadEnabled === 'true' && !!s.nagadNumber,
    nagadNumber: s.nagadNumber,
  };
  return (
    <div className="page-shell wide">
      <h1 className="page-title">Checkout</h1>
      <CheckoutForm cfg={cfg} savedAddresses={savedAddresses.map(a => ({id:a.id,label:a.label,recipient:a.recipient,phone:a.phone,address:a.address,district:a.district,isDefault:a.isDefault}))} />
    </div>
  );
}
