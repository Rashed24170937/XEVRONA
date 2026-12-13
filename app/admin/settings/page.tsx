import { requireStaff } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { Panel } from '@/components/admin/ui';
import { PasswordSettings } from '@/components/admin/password-settings';

export const metadata = { title: 'Account Settings', robots: { index: false } };

export default async function AdminSettingsPage() {
  const staff = await requireStaff('admin');
  return (
    <AdminShell staff={staff} portal="admin" title="Settings">
      <Panel title="Login & Password Security">
        <PasswordSettings hasPassword={Boolean(staff.passwordHash)} currentEmail={staff.email} portal="admin" />
      </Panel>
    </AdminShell>
  );
}
