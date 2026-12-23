import Link from 'next/link';
import { redirect } from 'next/navigation';
import type { Metadata } from 'next';
import { LoginForm } from '@/components/admin/login-form';
import { getStaff } from '@/lib/auth';

export const metadata: Metadata = { title: 'Admin Panel Login', robots: { index: false } };

export default async function Login() {
  const staff = await getStaff();
  if (staff) redirect('/admin');
  return (
    <div className="auth">
      <div className="auth-art"><div className="wordmark">XEVRONA</div><p>Admin Panel</p></div>
      <div className="auth-form">
        <h1>Admin Panel Login</h1>
        <p className="muted">Enter your Admin Member email and password. An email verification code is also required.</p>
        <LoginForm portal="admin" />
        <div style={{ marginTop: 22, textAlign: 'center' }}>
          <div style={{ display: "flex", justifyContent: "center", gap: 16, flexWrap: "wrap" }}><Link href="/superdomain/login" className="link-btn">Super Admin Login</Link><Link href="/" className="link-btn">Customer Homepage</Link></div>
        </div>
      </div>
    </div>
  );
}
