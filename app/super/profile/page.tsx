import { requireStaff } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { ProfilePanel } from '@/components/admin/profile-panel';

export const metadata = { title: 'My Profile', robots: { index: false } };

export default async function SuperProfilePage() {
  const staff = await requireStaff('super');
  return <AdminShell staff={staff} portal="super" title="My Profile"><ProfilePanel staff={staff} /></AdminShell>;
}
