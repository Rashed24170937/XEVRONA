import { redirect } from 'next/navigation';
import { getCustomer } from '@/lib/customer-auth';
import { CustomerAccount } from '@/components/customer-account';
export const metadata = { title: 'My Account | XEVRONA', robots: { index: false } };
export default async function AccountPage() {
  const customer = await getCustomer();
  if (!customer) redirect('/login');
  return <CustomerAccount customer={{
    name: customer.name, email: customer.email, image: customer.image,
    phone: customer.phone, gender: customer.gender, dateOfBirth: customer.dateOfBirth?.toISOString().slice(0,10) || '',
    shippingAddress: customer.shippingAddress, shippingCity: customer.shippingCity,
    shippingPostalCode: customer.shippingPostalCode, shippingCountry: customer.shippingCountry || 'Bangladesh',
    twoFactorEnabled: customer.twoFactorEnabled,
    googleConnected: Boolean(customer.googleId), facebookConnected: Boolean(customer.facebookId), hasPassword: Boolean(customer.passwordHash)
  }} />;
}