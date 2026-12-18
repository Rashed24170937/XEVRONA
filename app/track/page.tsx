import type { Metadata } from 'next';
import { trackOrder } from './actions';
import { LocaleText } from '@/components/locale-text';

export const metadata: Metadata = {
  title: 'Track Your Order',
  robots: { index: false, follow: true },
};

export default async function Track({ searchParams }: { searchParams: Promise<{ error?: string }> }) {
  const sp = await searchParams;
  const error = sp.error === 'limit'
    ? 'Too many attempts. Please wait 15 minutes and try again.'
    : sp.error === 'invalid'
      ? 'Enter a valid order number and mobile number.'
      : sp.error === 'notfound'
        ? 'Order number or mobile number did not match.'
        : '';

  return (
    <div className="form-card">
      <h1><LocaleText>Track Your Order</LocaleText></h1>
      <p className="muted"><LocaleText>Enter your order number and the mobile number you used to place the order.</LocaleText></p>
      <form action={trackOrder}>
        <input className="field" name="number" placeholder="অর্ডার নম্বর (XV…)" autoComplete="off" required maxLength={10} />
        <input className="field" name="phone" placeholder="মোবাইল নম্বর" type="tel" autoComplete="tel" required maxLength={20} />
        {error && <p className="form-error" role="alert">{error}</p>}
        <button className="button button-dark" style={{ width: '100%' }}><LocaleText>Track</LocaleText></button>
      </form>
    </div>
  );
}
