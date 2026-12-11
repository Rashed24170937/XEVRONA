import { redirect } from 'next/navigation';
import type { Metadata } from 'next';
import { LoginForm } from '@/components/admin/login-form';
import { getStaff } from '@/lib/auth';

export const metadata: Metadata = { title: 'Super Admin Login', robots: { index: false } };

export default async function Login() {
  const staff = await getStaff();
  if (staff && ('super' === 'admin' || staff.role === 'SUPER_ADMIN')) redirect('/super');
  return (
    <div className="auth">
      <div className="auth-art"><div className="wordmark">XEVRONA</div><p>Super Admin</p></div>
      <div className="auth-form">
        <h1>Login</h1>
        <p className="muted">Full control panel. Authorised Super Admins only. No password needed — enter the code sent to your email.</p>
        <LoginForm portal="super" />
      </div>
    </div>
  );
}
