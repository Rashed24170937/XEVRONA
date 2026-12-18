'use client';
import Link from 'next/link';
import { useEffect, useState } from 'react';
import { Menu, Search, ShoppingBag, UserRound, X, ShieldCheck, Truck, Headphones, Globe2, ChevronDown, Megaphone, TicketPercent, AlertTriangle, Info } from 'lucide-react';
import { useCart } from './cart-store';

type AnnouncementType = 'DISCOUNT' | 'COUPON' | 'URGENT' | 'INFO';
export function SiteHeader({ name, announcement, announcementBn, announcementType, announcementLink }: {
  name: string; announcement: string; announcementBn?: string; announcementType?: string; announcementLink?: string;
}) {
  const [open, setOpen] = useState(false);
  const [profileImage, setProfileImage] = useState<string | null>(null);
  const [locale, setLocale] = useState<'en' | 'bn'>('en');
  useEffect(() => { fetch('/api/customer/profile').then(r => r.ok ? r.json() : null).then(d => setProfileImage(d?.image || null)).catch(() => {}); }, []);
  const { count } = useCart();
  const links = [
    { href: '/shop', label: 'All Products' },
    { href: '/new-arrivals', label: 'New Arrivals' },
    { href: '/track', label: 'Track Order' },
    { href: '/pages/about', label: 'About Us' },
  ];
  const type = (announcementType || 'INFO') as AnnouncementType;
  const announcementIcon = type === 'COUPON' ? <TicketPercent /> : type === 'URGENT' ? <AlertTriangle /> : type === 'DISCOUNT' ? <Megaphone /> : <Info />;
  const message = locale === 'bn' && announcementBn ? announcementBn : announcement;
  return (
    <>
      <div className="utility-frame">
        <div className={`utility-bar ${announcement ? "" : "utility-no-announcement"}`}>
          <div className="utility-languages" aria-label="Language options">
            <Globe2 size={17} />
            <button type="button" className={locale === 'en' ? 'selected' : ''} onClick={() => setLocale('en')}>English</button>
            <span className="utility-separator">|</span>
            <button type="button" className={locale === 'bn' ? 'selected' : ''} onClick={() => setLocale('bn')}>বাংলা</button>
            <ChevronDown size={13} />
          </div>
          {announcement && (
            <div className={`live-announcement announcement-${type.toLowerCase()}`} role="status">
              {announcementLink ? <Link href={announcementLink}>{announcementIcon}<span>{message}</span></Link> : <><span className="announcement-icon">{announcementIcon}</span><span>{message}</span></>}
            </div>
          )}
          <div className="utility-benefits">
            <span><ShieldCheck />Secure Shopping</span><i />
            <span><Truck />Nationwide Delivery</span><i />
            <span><Headphones />24/7 Support</span>
          </div>
        </div>
      </div>
      <header className="header">
        <Link href="/" className="wordmark">{name}<span>®</span></Link>
        <nav className="desktop-nav">{links.map((l) => <Link key={l.href} href={l.href}>{l.label}</Link>)}</nav>
        <div className="header-actions">
          <Link href="/shop" aria-label="Search"><Search /></Link>
          <Link href="/account" aria-label="My Account" className="header-profile">{profileImage ? <img src={profileImage} alt="" /> : <UserRound />}</Link>
          <Link href="/cart" aria-label="Cart" className="cart-link"><ShoppingBag />{count > 0 && <b className="cart-count">{count}</b>}</Link>
          <button className="mobile-menu" aria-label="Menu" onClick={() => setOpen(!open)}>{open ? <X /> : <Menu />}</button>
        </div>
      </header>
      {open && <nav className="mobile-nav">{links.map((l) => <Link key={l.href} href={l.href} onClick={() => setOpen(false)}>{l.label}</Link>)}</nav>}
    </>
  );
}
