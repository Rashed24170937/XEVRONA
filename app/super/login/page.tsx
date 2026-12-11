import { redirect } from 'next/navigation';

export const metadata = { title: 'Super Admin Login', robots: { index: false } };

export default function LegacySuperAdminLogin() {
  redirect('/superdomain/login');
}
