import Link from 'next/link';
import { redirect } from 'next/navigation';
import type { Metadata } from 'next';
import { LoginForm } from '@/components/admin/login-form';
import { getStaff } from '@/lib/auth';

export const metadata: Metadata = { title: 'Admin Panel Login', robots: { index: false } };

export default async function Login() {
  const staff = await getStaff();
  if (staff && ('admin' === 'admin' || staff.role === 'SUPER_ADMIN')) redirect('/admin');
  return (
    <div className="auth">
      <div className="auth-art"><div className="wordmark">XEVRONA</div><p>Admin Panel</p></div>
      <div className="auth-form">
        <h1>Login</h1>
        <p className="muted">Log in to manage products, orders and customers. No password needed — enter the code sent to your email.</p>
        <LoginForm portal="admin" />
        <div style={{ marginTop: 22, textAlign: 'center' }}>
          <Link href="/" className="link-btn">Customer Homepage</Link>
        </div>
      </div>
    </div>
  );
}
