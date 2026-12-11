import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { Panel } from '@/components/admin/ui';
import { fmtDate } from '@/lib/format';

export const metadata = { title: 'Activity Log', robots: { index: false } };

export default async function Logs() {
  const me = await requireStaff('super');
  const logs = await prisma.auditLog.findMany({ orderBy: { createdAt: 'desc' }, take: 200 });
  return (
    <AdminShell staff={me} portal="super" title="Activity Log">
      <Panel title="Latest 200 activities">
        <div className="table-wrap"><table className="tbl">
          <thead><tr><th>Time</th><th>Who</th><th>Action</th></tr></thead>
          <tbody>{logs.map((l) => <tr key={l.id}><td>{fmtDate(l.createdAt)}</td><td>{l.actor}</td><td><b>{l.action}</b>{l.detail && <small>{l.detail}</small>}</td></tr>)}</tbody>
        </table></div>
      </Panel>
    </AdminShell>
  );
}
