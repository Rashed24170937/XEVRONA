import Link from 'next/link';
import { redirect } from 'next/navigation';
import { getCustomer } from '@/lib/customer-auth';
export const metadata = { title: 'My Account', robots: { index: false } };
export default async function AccountPage() {
  const customer = await getCustomer();
  if (!customer) redirect('/login');
  return <div className="page-shell"><div className="form-card" style={{maxWidth:620}}>
    <p className="section-kicker">XEVRONA ACCOUNT</p><h1>My Account</h1>
    <p className="muted">You are signed in.</p>
    <div className="order-box"><p><b>Name:</b> {customer.name}</p><p><b>Email:</b> {customer.email}</p></div>
    <h2 className="sub-title">Connect sign-in methods</h2>
    <p className="muted">To connect Google or Facebook to this account, first sign in with your email code, then choose a provider below using the same email address.</p>
    <Link className="button button-outline" style={{width:'100%',marginTop:8}} href="/api/customer/oauth/start/google">Connect Google</Link>
    <Link className="button button-outline" style={{width:'100%',marginTop:8}} href="/api/customer/oauth/start/facebook">Connect Facebook</Link>
    <Link className="button button-outline" href="/shop" style={{marginTop:18}}>Continue Shopping</Link>
    <form action="/api/customer/logout" method="post" style={{marginTop:14}}><button className="button button-dark">Sign Out</button></form>
  </div></div>;
}
