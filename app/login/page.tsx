import { redirect } from 'next/navigation';

export const metadata = {
  title: 'Login or Register | XEVRONA',
  robots: { index: false },
};

export default function LoginPage() {
  redirect('/login-design/index.html');
}
