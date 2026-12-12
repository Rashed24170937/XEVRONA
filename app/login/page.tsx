import type { Metadata } from 'next';
import { CustomerLogin } from '@/components/customer-login';
import { Suspense } from 'react';
export const metadata: Metadata = { title: 'Sign in or Create Account' };
export default function LoginPage() { return <Suspense fallback={<div className="page-shell">Loading…</div>}><CustomerLogin /></Suspense>; }
