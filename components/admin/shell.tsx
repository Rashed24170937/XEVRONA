import Link from 'next/link';
import { LayoutDashboard, LogOut, Menu, Package, ScrollText, Settings, ShieldCheck, ShoppingBag, Store, Tags, Users, UserRound } from 'lucide-react';

type Staff = { image?: string | null; name: string; email: string; role: string; canReadProducts?: boolean; canCreateProducts?: boolean };

const storeNav = [
  { href: '/admin', label: 'Dashboard', icon: LayoutDashboard },
  { href: '/admin/profile', label: 'My Profile', icon: UserRound },
  { href: '/admin/settings', label: 'Settings', icon: Settings },
  { href: '/admin/announcements', label: 'Live Announcement', icon: ScrollText },
  { href: '/admin/orders', label: 'Orders', icon: ShoppingBag },
  { href: '/admin/products', label: 'Products', icon: Package },
  { href: '/admin/categories', label: 'Categories', icon: Tags },
  { href: '/admin/customers', label: 'Customers', icon: Users },
];
const superNav = [
  { href: '/super', label: 'Super Dashboard', icon: ShieldCheck },
  { href: '/admin', label: 'Admin Dashboard', icon: LayoutDashboard },
  { href: '/super/categories', label: 'Categories', icon: Tags },
  { href: '/super/profile', label: 'My Profile', icon: UserRound },
  { href: '/super/team', label: 'Admin Team', icon: Users },
  { href: '/super/settings', label: 'Site Settings', icon: Settings },
  { href: '/super/logs', label: 'Activity Log', icon: ScrollText },
];

export function AdminShell({ staff, portal, title, children }: { staff: Staff; portal: 'admin' | 'super'; title: string; children: React.ReactNode }) {
  const isSuper = staff.role === 'SUPER_ADMIN';
  const canReadProducts = isSuper || staff.canReadProducts;
  const canCreateProducts = isSuper || staff.canCreateProducts;
  const Item = ({ href, label, icon: Icon }: (typeof storeNav)[number]) => (
    <Link href={href} className="nav-item"><Icon size={17} />{label}</Link>
  );
  return (
    <div className="adm">
      <input type="checkbox" id="nav-toggle" className="nav-toggle" />
      <aside className="sidebar">
        <div className="side-brand">XEVRONA<small>{portal === 'super' ? 'SUPER ADMIN' : 'ADMIN'}</small></div>
        {portal === 'super' ? (
          <>
            <div className="nav-group">Control Panel</div>
            {superNav.slice(0, 2).map((n) => <Item key={n.href} {...n} />)}
            <div className="nav-group">Store Management</div>
            <Item {...superNav[2]} />
            <Item {...storeNav[3]} />
            <Item {...storeNav[4]} />
            <Item {...storeNav[5]} />
            <Item {...storeNav[7]} />
            <div className="nav-group">Super Admin</div>
            {superNav.slice(3).map((n) => <Item key={n.href} {...n} />)}
          </>
        ) : (
          <>
            <div className="nav-group">Admin Panel</div>
            {storeNav.filter((n) => (n.href !== '/admin/products' && n.href !== '/admin/categories') || canReadProducts).map((n) => <Item key={n.href} {...n} />)}
            {!canReadProducts && canCreateProducts && <Link href="/admin/products/new" className="nav-item"><Package size={17} />New Product</Link>}
          </>
        )}
        <div className="nav-group">Site</div>
        <a className="nav-item" href="/" target="_blank" rel="noreferrer"><Store size={17} />View Store</a>
      </aside>
      <label htmlFor="nav-toggle" className="scrim" />
      <div className="adm-main">
        <header className="topbar">
          <label htmlFor="nav-toggle" className="burger"><Menu size={20} /></label>
          <h1>{title}</h1>
          <div className="top-user">
            <div className="top-user-avatar">{staff.image ? <img src={staff.image} alt="" /> : <span>{staff.name.trim().charAt(0).toUpperCase()}</span>}</div>
            <div><b>{staff.name}</b><small>{isSuper ? 'Super Admin' : 'Admin'}</small></div>
            <form action="/api/auth/logout" method="post">
              <input type="hidden" name="portal" value={portal} />
              <button className="icon-btn" title="Log out"><LogOut size={17} /></button>
            </form>
          </div>
        </header>
        <div className="adm-content">{children}</div>
      </div>
    </div>
  );
}
