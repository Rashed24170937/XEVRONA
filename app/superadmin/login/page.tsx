import { redirect } from 'next/navigation';
import type { Metadata } from 'next';
import { LoginForm } from '@/components/admin/login-form';
import { getStaff } from '@/lib/auth';

export const metadata: Metadata = { title: 'Super Admin Panel Login', robots: { index: false } };

export default async function Login() {
  const staff = await getStaff();
  if (staff?.role === 'SUPER_ADMIN') redirect('/superadmin');
  return (
    <div className="auth">
      <div className="auth-art"><div className="wordmark">XEVRONA</div><p>Super Admin Panel</p></div>
      <div className="auth-form">
        <h1>Super Admin Panel Login</h1>
        <p className="muted">Sign in with your authorised Super Admin email and password.</p>
        <LoginForm portal="super" />
      </div>
    </div>
  );
}
