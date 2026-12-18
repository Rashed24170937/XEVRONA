'use client';
import Link from 'next/link';
import type { Settings } from '@/lib/settings';
import { useLocale } from './locale-provider';

export function SiteFooter({ s }: { s: Settings }) {
  const { t } = useLocale();
  return (
    <footer className="footer">
      <div className="footer-top">
        <div className="footer-brand">
          <div className="wordmark">{s.storeName}</div>
          <p>{s.tagline}</p>
        </div>
        <div className="footer-col">
          <h4>{t('Shop')}</h4>
          <Link href="/shop">{t('All Products')}</Link>
          <Link href="/new-arrivals">{t('New Arrivals')}</Link>
          <Link href="/track">{t('Track Order')}</Link>
          <Link href="/cart">{t('Cart')}</Link>
        </div>
        <div className="footer-col">
          <h4>{t('Information')}</h4>
          <Link href="/pages/about">{t('About Us')}</Link>
          <Link href="/pages/returns">{t('Returns & Refunds')}</Link>
          <Link href="/pages/shipping">{t('Delivery Information')}</Link>
          <Link href="/pages/privacy">{t('Privacy Policy')}</Link>
          <Link href="/pages/terms">{t('Terms & Conditions')}</Link>
        </div>
        <div className="footer-col">
          <h4>{t('Contact')}</h4>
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
