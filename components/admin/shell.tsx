import Link from 'next/link';
import { LayoutDashboard, LogOut, Menu, Package, ScrollText, Settings, ShieldCheck, ShoppingBag, Store, Tags, Users, UserRound } from 'lucide-react';

type Staff = { image?: string | null; name: string; email: string; role: string; canReadProducts?: boolean; canCreateProducts?: boolean; canManageInventory?: boolean };

const storeNav = [
  { href: '/admin', label: 'Dashboard', icon: LayoutDashboard },
  { href: '/admin/orders', label: 'Orders', icon: ShoppingBag },
  { href: '/admin/products', label: 'Products', icon: Package },
  { href: '/admin/inventory/history', label: 'Inventory History', icon: ScrollText },
  { href: '/admin/inventory/low-stock', label: 'Low-stock Alerts', icon: Package },
  { href: '/admin/categories', label: 'Categories', icon: Tags },
  { href: '/admin/customers', label: 'Customers', icon: Users },
  { href: '/admin/announcements', label: 'Live Announcement', icon: ScrollText },
  { href: '/admin/profile', label: 'My Profile', icon: UserRound },
  { href: '/admin/settings', label: 'Settings', icon: Settings },
];

const ownerNav = [
  { href: '/super/team', label: 'Admin Team & Permissions', icon: Users },
  { href: '/super/settings', label: 'Website Settings', icon: Settings },
  { href: '/super/logs', label: 'Activity & Audit Logs', icon: ScrollText },
  { href: '/admin/profit', label: 'Profit & Finance', icon: Store },
];

export function AdminShell({ staff, portal, title, children }: { staff: Staff; portal: 'admin' | 'super'; title: string; children: React.ReactNode }) {
  const isSuper = staff.role === 'SUPER_ADMIN';
  const canReadProducts = isSuper || staff.canReadProducts;
  const canCreateProducts = isSuper || staff.canCreateProducts;
  const canManageInventory = isSuper || staff.canManageInventory;
  const visibleStoreNav = storeNav.filter((n) => {
    if ((n.href === '/admin/products' || n.href === '/admin/categories') && !canReadProducts) return false;
    if (n.href.startsWith('/admin/inventory/') && !canManageInventory) return false;
    return true;
  });
  const Item = ({ href, label, icon: Icon }: (typeof storeNav)[number]) => (
    <Link href={href} className="nav-item"><Icon size={17} />{label}</Link>
  );
  return (
    <div className="adm">
      <input type="checkbox" id="nav-toggle" className="nav-toggle" />
      <aside className="sidebar">
        <div className="side-brand">XEVRONA<small>{isSuper ? 'UNIFIED CONTROL CENTER · OWNER' : 'UNIFIED CONTROL CENTER · ADMIN'}</small></div>
        <div className="nav-group">Store Management</div>
        {visibleStoreNav.map((n) => <Item key={n.href} {...n} />)}
        {!canReadProducts && canCreateProducts && <Link href="/admin/products/new" className="nav-item"><Package size={17} />New Product</Link>}
        {isSuper && <>
          <div className="nav-group">Owner Controls</div>
          {ownerNav.map((n) => <Item key={n.href} {...n} />)}
          <div className="nav-group">Security</div>
          <Link href="/super" className="nav-item"><ShieldCheck size={17} />Owner Overview</Link>
        </>}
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
            <div><b>{staff.name}</b><small>{isSuper ? 'Super Admin · Full Access' : 'Admin · Assigned Access'}</small></div>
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
