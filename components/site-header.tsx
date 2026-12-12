'use client';
import Link from 'next/link';
import { useEffect, useState } from 'react';
import { Menu, Search, ShoppingBag, UserRound, X } from 'lucide-react';
import { useCart } from './cart-store';

export function SiteHeader({ name, announcement }: { name: string; announcement: string }) {
  const [open, setOpen] = useState(false);
  const [profileImage, setProfileImage] = useState<string | null>(null);
  useEffect(() => { fetch('/api/customer/profile').then(r => r.ok ? r.json() : null).then(d => setProfileImage(d?.image || null)).catch(() => {}); }, []);
  const { count } = useCart();
  const links = [
    { href: '/shop', label: 'All Products' },
    { href: '/shop?sort=new', label: 'New Arrivals' },
    { href: '/track', label: 'Track Order' },
    { href: '/pages/about', label: 'About Us' },
  ];
  return (
    <>
      {announcement && <div className="announcement">{announcement}</div>}
      <header className="header">
        <Link href="/" className="wordmark" aria-label="XEVRONA home">
          <img className="xevrona-brand-logo" src="/brand/xevrona-global-logo.svg" alt="XEVRONA — Shop Global • Live Better" />
        </Link>
        <nav className="desktop-nav">{links.map((l) => <Link key={l.href} href={l.href}>{l.label}</Link>)}</nav>
        <div className="header-actions">
          <Link href="/shop" aria-label="Search"><Search /></Link>
          <Link href="/account" aria-label="My Account" className="header-profile">{profileImage ? <img src={profileImage} alt="" /> : <UserRound />}</Link>
          <Link href="/cart" aria-label="Cart" className="cart-link">
            <ShoppingBag />
            {count > 0 && <b className="cart-count">{count}</b>}
          </Link>
          <button className="mobile-menu" aria-label="Menu" onClick={() => setOpen(!open)}>{open ? <X /> : <Menu />}</button>
        </div>
      </header>
      {open && (
        <nav className="mobile-nav">
          {links.map((l) => <Link key={l.href} href={l.href} onClick={() => setOpen(false)}>{l.label}</Link>)}
        </nav>
      )}
    </>
  );
}
