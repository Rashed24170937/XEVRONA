import { redirect } from 'next/navigation';

export const metadata = { title: 'Profit & Finance', robots: { index: false } };

export default function LegacyProfitPage() {
  redirect('/superadmin/profit');
}
