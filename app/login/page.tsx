import type { Metadata } from 'next';
import { CustomerLogin } from '@/components/customer-login';
export const metadata: Metadata = { title: 'Sign in or Create Account' };
export default function LoginPage() { return <CustomerLogin />; }
