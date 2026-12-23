import Link from 'next/link';
import { redirect } from 'next/navigation';
import type { Metadata } from 'next';
import { LoginForm } from '@/components/admin/login-form';
import { getStaff } from '@/lib/auth';

export const metadata: Metadata = { title: 'Super Admin Login', robots: { index: false } };

export default async function Login() {
  const staff = await getStaff();
  if (staff?.role === 'SUPER_ADMIN') redirect('/superadmin');
  return (
    <div className="auth">
      <div className="auth-art"><div className="wordmark">XEVRONA</div><p>Super Admin</p></div>
      <div className="auth-form">
        <h1>Super Admin Login</h1>
        <p className="muted">Sign in with your authorised Super Admin email and password.</p>
        <LoginForm portal="super" />
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 12, flexWrap: 'wrap', marginTop: 22 }}>
          <Link href="/admin/login" className="link-btn">Admin Panel Login</Link>
          <Link href="/" className="link-btn">Customer Interface</Link>
        </div>
      </div>
    </div>
  );
}
