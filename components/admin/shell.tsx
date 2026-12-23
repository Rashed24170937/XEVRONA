import Link from 'next/link';
import { LayoutDashboard, LogOut, Menu, Package, ScrollText, Settings, ShoppingBag, Store, Tags, Users, UserRound } from 'lucide-react';

type Staff = { image?: string | null; name: string; email: string; role: string; canReadProducts?: boolean; canCreateProducts?: boolean; canManageInventory?: boolean; canReadOrders?: boolean; canReadCustomers?: boolean; canManageAnnouncements?: boolean };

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
  { href: '/super/settings', label: 'Website & Security Settings', icon: Settings },
  { href: '/super/logs', label: 'Activity & Audit Logs', icon: ScrollText },
  { href: '/superadmin/profit', label: 'Profit & Finance', icon: ScrollText },
];

export function AdminShell({ staff, portal, title, children }: { staff: Staff; portal: 'admin' | 'super'; title: string; children: React.ReactNode }) {
  const isSuper = portal === 'super' && staff.role === 'SUPER_ADMIN';
  const canReadProducts = staff.role === 'SUPER_ADMIN' || staff.canReadProducts;
  const canCreateProducts = staff.role === 'SUPER_ADMIN' || staff.canCreateProducts;
  const canManageInventory = staff.role === 'SUPER_ADMIN' || staff.canManageInventory;
  const visibleStoreNav = storeNav.filter((n) => {
    if ((n.href === '/admin/products' || n.href === '/admin/categories') && !canReadProducts) return false;
    if (n.href.startsWith('/admin/inventory/') && !canManageInventory) return false;
    if (n.href === '/admin/orders' && !staff.canReadOrders) return false;
    if (n.href === '/admin/customers' && !staff.canReadCustomers) return false;
    if (n.href === '/admin/announcements' && !staff.canManageAnnouncements) return false;
    return true;
  });
  const Item = ({ href, label, icon: Icon }: (typeof storeNav)[number]) => (
    <Link href={href} className="nav-item"><Icon size={17} />{label}</Link>
  );
  return (
    <div className="adm">
      <input type="checkbox" id="nav-toggle" className="nav-toggle" />
      <aside className="sidebar">
        <div className="side-brand">XEVRONA<small>{isSuper ? 'OWNER CONTROL CENTER' : 'ADMIN CONTROL CENTER'}</small></div>
        {isSuper ? <>
          <div className="nav-group">Super Admin Controls</div>
          {ownerNav.map((n) => <Item key={n.href} {...n} />)}
          <div className="nav-group">Store Overview</div>
          <Link href="/superadmin" className="nav-item"><LayoutDashboard size={17} />Super Admin Dashboard</Link>
        </> : <>
          <div className="nav-group">Store Management</div>
          {visibleStoreNav.map((n) => <Item key={n.href} {...n} />)}
          {!canReadProducts && canCreateProducts && <Link href="/admin/products/new" className="nav-item"><Package size={17} />New Product</Link>}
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
            <div><b>{staff.name}</b><small>{isSuper ? 'Super Admin · Owner Controls' : 'Admin · Assigned Access'}</small></div>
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
