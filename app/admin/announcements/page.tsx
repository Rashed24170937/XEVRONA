import { redirect } from 'next/navigation';
import { requireStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { AdminShell } from '@/components/admin/shell';
import { Panel } from '@/components/admin/ui';
import { saveAnnouncement } from '@/app/actions/announcement';

export const metadata = { title: 'Live Announcement', robots: { index: false } };

export default async function AnnouncementsPage({ searchParams }: { searchParams: Promise<{ saved?: string; error?: string }> }) {
  const staff = await requireStaff('admin');
  if (staff.role !== 'ADMIN' && staff.role !== 'SUPER_ADMIN') redirect('/admin');
  const params = await searchParams;
  const rows = await prisma.setting.findMany({ where: { key: { in: ['announcement', 'announcementBn', 'announcementType', 'announcementLink', 'announcementEnabled'] } } });
  const values = Object.fromEntries(rows.map((row) => [row.key, row.value]));
  const types = [
    ['INFO', 'General notice'],
    ['DISCOUNT', 'Live discount'],
    ['COUPON', 'Coupon code'],
    ['URGENT', 'Urgent message'],
  ];
  return (
    <AdminShell staff={staff} portal={staff.role === 'SUPER_ADMIN' ? 'super' : 'admin'} title="Live Announcement">
      <Panel title="Storefront announcement">
        <p className="muted">Publish a message in the top utility bar. Both Admin and Super Admin can manage this content. Use a short message so it remains readable on mobile.</p>
        {params.saved && <p className="success-note">Announcement settings saved.</p>}
        {params.error && <p className="form-error">{params.error === 'link' ? 'Use a secure https:// URL or an internal path.' : 'Add a message before publishing.'}</p>}
        <form action={saveAnnouncement} className="stack">
          <div className="form-grid">
            <label><span className="lbl">Announcement type</span><select className="field" name="announcementType" defaultValue={values.announcementType || 'INFO'}>{types.map(([value, label]) => <option key={value} value={value}>{label}</option>)}</select></label>
            <label><span className="lbl">Offer / coupon link (optional)</span><input className="field" name="announcementLink" defaultValue={values.announcementLink || ''} placeholder="/shop or https://…" /></label>
            <label className="full"><span className="lbl">English message</span><input className="field" name="announcement" maxLength={240} defaultValue={values.announcement ?? 'Welcome to XEVRONA'} placeholder="e.g. Use code XEV10 for 10% off" /></label>
            <label className="full"><span className="lbl">বাংলা মেসেজ</span><input className="field" name="announcementBn" maxLength={240} defaultValue={values.announcementBn || ''} placeholder="যেমন: XEV10 কোডে ১০% ছাড়" /></label>
          </div>
          <label className="check"><input type="checkbox" name="announcementEnabled" defaultChecked={values.announcementEnabled !== 'false'} /> Publish announcement on the website</label>
          <div className="row-end"><button className="button button-dark">Save & Publish</button></div>
        </form>
      </Panel>
    </AdminShell>
  );
}
