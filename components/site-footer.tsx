import Link from 'next/link';
import type { Settings } from '@/lib/settings';

export function SiteFooter({ s }: { s: Settings }) {
  return (
    <footer className="footer">
      <div className="footer-top">
        <div className="footer-brand">
          <div className="wordmark">{s.storeName}</div>
          <p>{s.tagline}</p>
        </div>
        <div className="footer-col">
          <h4>Shop</h4>
          <Link href="/shop">All Products</Link>
          <Link href="/new-arrivals">New Arrivals</Link>
          <Link href="/track">Track Order</Link>
          <Link href="/cart">Cart</Link>
        </div>
        <div className="footer-col">
          <h4>Information</h4>
          <Link href="/pages/about">About Us</Link>
          <Link href="/pages/returns">Returns & Refunds</Link>
          <Link href="/pages/shipping">Delivery Information</Link>
          <Link href="/pages/privacy">Privacy Policy</Link>
          <Link href="/pages/terms">Terms & Conditions</Link>
        </div>
        <div className="footer-col">
          <h4>Contact</h4>
          <a href={`tel:${s.phone}`}>{s.phone}</a>
          <a href={`mailto:${s.email}`}>{s.email}</a>
          {s.whatsapp && <a href={`https://wa.me/88${s.whatsapp.replace(/\D/g, '').replace(/^88/, '')}`}>WhatsApp</a>}
          {s.facebook && <a href={s.facebook}>Facebook</a>}
          <a>{s.address}</a>
        </div>
      </div>
      <div className="footer-bottom">
        <span>© {new Date().getFullYear()} {s.storeName}. All rights reserved.</span>
        <span>Cash on Delivery · bKash · Nagad · Rocket · Card</span>
      </div>
    </footer>
  );
}
