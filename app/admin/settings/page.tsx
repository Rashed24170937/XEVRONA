import { requireStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { AdminShell } from '@/components/admin/shell';
import { Panel } from '@/components/admin/ui';
import { PasswordSettings } from '@/components/admin/password-settings';
import { PasskeySettings } from '@/components/admin/passkey-settings';

export const metadata = { title: 'Account Settings', robots: { index: false } };

export default async function AdminSettingsPage() {
  const staff = await requireStaff('admin');
  const passkeys = await prisma.staffPasskey.findMany({
    where: { staffId: staff.id },
    orderBy: { createdAt: 'desc' },
    select: { id: true, name: true, deviceType: true, backedUp: true, createdAt: true, lastUsedAt: true },
  });
  return (
    <AdminShell staff={staff} portal="admin" title="Settings">
      <Panel title="Login & Password Security">
        <PasswordSettings hasPassword={Boolean(staff.passwordHash)} currentEmail={staff.email} portal="admin" />
      </Panel>
      <Panel title="Passkeys">
        <PasskeySettings portal="admin" passkeys={passkeys.map((key) => ({
          ...key,
          createdAt: key.createdAt.toISOString(),
          lastUsedAt: key.lastUsedAt?.toISOString() ?? null,
        }))} />
      </Panel>
    </AdminShell>
  );
}
