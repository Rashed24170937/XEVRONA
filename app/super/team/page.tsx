import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { Panel, Pill } from '@/components/admin/ui';
import { addStaff, deleteStaff, saveStaffPermissions, toggleStaff } from '@/app/actions/super';
import { fmtDate } from '@/lib/format';

export const metadata = { title: 'Admin Team', robots: { index: false } };

const ADMIN_PERMISSIONS = [
  { key: 'canReadProducts', label: 'Read products' },
  { key: 'canCreateProducts', label: 'Create products' },
  { key: 'canEditProducts', label: 'Edit products' },
  { key: 'canPublishProducts', label: 'Publish products' },
  { key: 'canArchiveProducts', label: 'Archive products' },
  { key: 'canDeleteProducts', label: 'Delete products' },
  { key: 'canManageInventory', label: 'Manage inventory' },
  { key: 'canReadOrders', label: 'View orders' },
  { key: 'canManageOrders', label: 'Manage orders & payment status' },
  { key: 'canReadCustomers', label: 'View customer profiles & history' },
  { key: 'canManageAnnouncements', label: 'Manage storefront announcements' },
] as const;

export default async function Team({ searchParams }: { searchParams: Promise<Record<string, string | undefined>> }) {
  const me = await requireStaff('super');
  const sp = await searchParams;
  const team = await prisma.staff.findMany({ orderBy: { createdAt: 'asc' } });
  return (
    <AdminShell staff={me} portal="super" title="Admin Team">
      <div className="grid-2 uneven">
        <Panel title="Team Members">
          {sp.error === "member-exists" && <p className="form-error">This email already belongs to a team member. Existing account details were not changed.</p>}
          <div className="table-wrap"><table className="tbl">
            <thead><tr><th>Name</th><th>Role</th><th>Assigned Permissions</th><th>Last Login</th><th></th></tr></thead>
            <tbody>{team.map((s) => (
              <tr key={s.id}>
                <td><b>{s.name}</b><small>{s.email}</small></td>
                <td>{s.role === 'SUPER_ADMIN' ? 'Super Admin' : 'Admin'} {!s.active && <Pill code="FAILED" label="Disabled" />}</td>
                <td>{s.role === 'ADMIN' ? (
                  <form action={saveStaffPermissions} className="stack">
                    <input type="hidden" name="id" value={s.id} />
                    {ADMIN_PERMISSIONS.map(({ key, label }) => <label className="choice" key={key}><input type="checkbox" name={key} defaultChecked={s[key]} /> {label}</label>)}
                    <button className="button button-outline sm">Save permissions</button>
                  </form>
                ) : 'All permissions'}</td>
                <td>{s.lastLoginAt ? fmtDate(s.lastLoginAt) : '—'}</td>
                <td className="act">{s.id !== me.id && (<>
                  <form action={toggleStaff}><input type="hidden" name="id" value={s.id} /><button className="link-btn">{s.active ? 'Disable' : 'Enable'}</button></form>
                  <form action={deleteStaff}><input type="hidden" name="id" value={s.id} /><button className="link-btn danger">Delete</button></form>
                </>)}</td>
              </tr>
            ))}</tbody>
          </table></div>
        </Panel>
        <Panel title="Add New Member">
          <form action={addStaff} className="stack">
            <input className="field" name="name" placeholder="Name" />
            <input className="field" name="email" type="email" placeholder="Email *" required />
            <input className="field" name="password" type="password" placeholder="Initial password (12+ characters) *" minLength={12} maxLength={128} required />
            <select className="field" name="role"><option value="ADMIN">Admin</option><option value="SUPER_ADMIN">Super Admin</option></select>
            <div className="stack">
              <b>Initial permissions</b>
              {ADMIN_PERMISSIONS.map(({ key, label }) => <label className="choice" key={key}><input type="checkbox" name={key} /> {label}</label>)}
            </div>
            <button className="button button-dark">Add</button>
            <p className="muted">Super Admin accounts use the separate owner portal. Admins can access only the permissions selected here; changes take effect immediately.</p>
          </form>
        </Panel>
      </div>
    </AdminShell>
  );
}