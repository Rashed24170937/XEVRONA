import { redirect } from 'next/navigation';
import { requireStaff } from '@/lib/auth';

export const metadata = { title: 'XEVRONA Control Center', robots: { index: false } };

export default async function SuperHome() {
  await requireStaff('super');
  redirect('/admin');
}
