import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { Panel, Pill } from '@/components/admin/ui';
import { addStaff, deleteStaff, toggleProductPermission, toggleStaff } from '@/app/actions/super';
import { fmtDate } from '@/lib/format';

export const metadata = { title: 'Admin Team', robots: { index: false } };

export default async function Team() {
  const me = await requireStaff('super');
  const team = await prisma.staff.findMany({ orderBy: { createdAt: 'asc' } });
  return (
    <AdminShell staff={me} portal="super" title="Admin Team">
      <div className="grid-2 uneven">
        <Panel title="Team Members">
          <div className="table-wrap"><table className="tbl">
            <thead><tr><th>Name</th><th>Role</th><th>Product Access</th><th>Last Login</th><th></th></tr></thead>
            <tbody>{team.map((s) => (
              <tr key={s.id}>
                <td><b>{s.name}</b><small>{s.email}</small></td>
                <td>{s.role === 'SUPER_ADMIN' ? 'Super Admin' : 'Admin'} {!s.active && <Pill code="FAILED" label="Disabled" />}</td>
                <td>{s.role === 'ADMIN' ? <form action={toggleProductPermission}><input type="hidden" name="id" value={s.id} /><input type="hidden" name="enabled" value={s.canManageProducts ? 'false' : 'true'} /><button className="link-btn">{s.canManageProducts ? 'Enabled — Revoke' : 'Disabled — Grant'}</button></form> : 'All permissions'}</td>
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
            <select className="field" name="role"><option value="ADMIN">Admin (orders and customers)</option><option value="SUPER_ADMIN">Super Admin (everything)</option></select>
            <label className="choice"><input type="checkbox" name="canManageProducts" /> Allow product and category management</label>
            <button className="button button-dark">Add</button>
            <p className="muted">Each team member signs in with email, password, then an email verification code. Product access can be granted or revoked here at any time.</p>
          </form>
        </Panel>
      </div>
    </AdminShell>
  );
}