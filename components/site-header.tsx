'use client';
import Link from 'next/link';
import { useEffect, useState } from 'react';
import { Menu, Search, ShoppingBag, UserRound, X } from 'lucide-react';
import { useCart } from './cart-store';

function XevronaBrandMark() {
  return (
    <svg className="xevrona-brand-mark" viewBox="0 0 88 72" role="img" aria-label="XEVRONA global shopping logo">
      <defs>
        <linearGradient id="xevrona-gold" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stopColor="#f2e3bf" />
          <stop offset=".52" stopColor="#b99a63" />
          <stop offset="1" stopColor="#e9d7ad" />
        </linearGradient>
        <linearGradient id="xevrona-navy" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stopColor="#344f70" />
          <stop offset="1" stopColor="#10243d" />
        </linearGradient>
      </defs>
      <circle cx="43" cy="24" r="19" fill="#f4f0e7" stroke="#b99a63" strokeWidth="2.4" />
      <path d="M25 19c8-10 24-13 35-5M25 29c9 9 26 10 36 1M43 5c-7 10-7 28 0 38M43 5c7 10 7 28 0 38" fill="none" stroke="#28435f" strokeWidth="1.5" opacity=".8" />
      <path d="M8 26 29 31 43 46 58 31 79 26 57 53 43 65 29 53Z" fill="url(#xevrona-navy)" stroke="#d8c39b" strokeWidth="1.2" />
      <path d="M9 49C25 65 57 65 79 12" fill="none" stroke="url(#xevrona-gold)" strokeWidth="4.2" strokeLinecap="round" />
      <g transform="translate(47 35)" fill="none" stroke="#ead8b2" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
        <path d="M0 0h5l4 17h19l4-12H8" />
        <path d="M11 9h18M13 13h15" />
        <circle cx="13" cy="22" r="2.4" fill="#ead8b2" />
        <circle cx="27" cy="22" r="2.4" fill="#ead8b2" />
      </g>
    </svg>
  );
}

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
          <XevronaBrandMark />
          <span className="wordmark-copy"><strong>{name}</strong><small>Shop Global • Live Better</small></span>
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
