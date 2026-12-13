import { requireStaff } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { ProfilePanel } from '@/components/admin/profile-panel';

export const metadata = { title: 'My Profile', robots: { index: false } };

export default async function AdminProfilePage() {
  const staff = await requireStaff('admin');
  return <AdminShell staff={staff} portal="admin" title="My Profile"><ProfilePanel staff={staff} /></AdminShell>;
}
