import type { Metadata } from 'next';
import { trackOrder } from './actions';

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
      <h1>Track Your Order</h1>
      <p className="muted">Enter your order number and the mobile number you used to place the order.</p>
      <form action={trackOrder}>
        <input className="field" name="number" placeholder="Order number (XV…)" autoComplete="off" required maxLength={10} />
        <input className="field" name="phone" placeholder="Mobile number" type="tel" autoComplete="tel" required maxLength={20} />
        {error && <p className="form-error" role="alert">{error}</p>}
        <button className="button button-dark" style={{ width: '100%' }}>Track</button>
      </form>
    </div>
  );
}
