'use client';
import Link from 'next/link';
import { useEffect, useState } from 'react';
import { usePathname } from 'next/navigation';
import { useLocale } from './locale-provider';
import { Menu, Search, ShoppingBag, UserRound, X, ShieldCheck, Truck, Headphones, Megaphone, TicketPercent, AlertTriangle, Info } from 'lucide-react';
import { useCart } from './cart-store';

type AnnouncementType = 'DISCOUNT' | 'COUPON' | 'URGENT' | 'INFO';
export function SiteHeader({ name, announcement, announcementBn, announcementType, announcementLink }: {
  name: string; announcement: string; announcementBn?: string; announcementType?: string; announcementLink?: string;
}) {
  const [open, setOpen] = useState(false);
  const [profileImage, setProfileImage] = useState<string | null>(null);
  const pathname = usePathname() || '/';
  const isCustomerSite = !/^\/(admin|super|superdomain)(\/|$)/.test(pathname);
  const { locale, setLocale, t } = useLocale();
  useEffect(() => { fetch('/api/customer/profile').then(r => r.ok ? r.json() : null).then(d => setProfileImage(d?.image || null)).catch(() => {}); }, []);
  const { count } = useCart();
  const links = [
    { href: '/shop', label: t('All Products') },
    { href: '/new-arrivals', label: t('New Arrivals') },
    { href: '/track', label: t('Track Order') },
    { href: '/pages/about', label: t('About Us') },
  ];
  const type = (announcementType || 'INFO') as AnnouncementType;
  const announcementIcon = type === 'COUPON' ? <TicketPercent /> : type === 'URGENT' ? <AlertTriangle /> : type === 'DISCOUNT' ? <Megaphone /> : <Info />;
  const message = announcement;
  return (
    <>
      <div className="utility-frame">
        <div className={`utility-bar ${announcement ? "" : "utility-no-announcement"}`}>
          {isCustomerSite && <div className="utility-languages" aria-label="Language options">
            
            <button type="button" className={locale === 'en' ? 'selected' : ''} onClick={() => setLocale('en')}>English</button>
            <span className="utility-separator">|</span>
            <button type="button" className={locale === 'bn' ? 'selected' : ''} onClick={() => setLocale('bn')}>বাংলা</button>
          </div>}
          {announcement && (
            <div className={`live-announcement announcement-${type.toLowerCase()}`} role="status">
              {announcementLink ? <Link href={announcementLink}>{announcementIcon}<span>{message}</span></Link> : <><span className="announcement-icon">{announcementIcon}</span><span>{message}</span></>}
            </div>
          )}
          <div className="utility-benefits">
            <span><ShieldCheck />{t('Secure Shopping')}</span><i />
            <span><Truck />{t('Nationwide Delivery')}</span><i />
            <span><Headphones />{t('24/7 Support')}</span>
          </div>
        </div>
      </div>
      <header className="header">
        <Link href="/" className="wordmark">{name}<span>®</span></Link>
        <nav className="desktop-nav">{links.map((l) => <Link key={l.href} href={l.href}>{l.label}</Link>)}</nav>
        <div className="header-actions">
          <Link href="/shop" aria-label={t("Search")}><Search /></Link>
          <Link href="/account" aria-label={t("My Account")} className="header-profile">{profileImage ? <img src={profileImage} alt="" /> : <UserRound />}</Link>
          <Link href="/cart" aria-label={t("Cart")} className="cart-link"><ShoppingBag />{count > 0 && <b className="cart-count">{count}</b>}</Link>
          <button className="mobile-menu" aria-label="Menu" onClick={() => setOpen(!open)}>{open ? <X /> : <Menu />}</button>
        </div>
      </header>
      {open && <nav className="mobile-nav">{links.map((l) => <Link key={l.href} href={l.href} onClick={() => setOpen(false)}>{l.label}</Link>)}</nav>}
    </>
  );
}
