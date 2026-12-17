import Link from 'next/link';
import type { Metadata } from 'next';
import { ShieldCheck, Trash2 } from 'lucide-react';

export const metadata: Metadata = {
  title: 'Request Account Deletion | XEVRONA',
  description: 'How to request permanent deletion of your XEVRONA customer account and associated personal information.',
};

export default function AccountDeletionPage() {
  return (
    <main className="legal-page">
      <section className="legal-hero">
        <div className="legal-hero-inner">
          <Link href="/" className="legal-back">Back to Home</Link>
          <div className="legal-eyebrow"><ShieldCheck size={15} /> ACCOUNT &amp; PRIVACY</div>
          <h1>Account <em>Deletion</em></h1>
          <p>Request permanent deletion of your XEVRONA customer account.</p>
          <span className="legal-updated">XEVRONA CUSTOMER SUPPORT</span>
        </div>
      </section>
      <div className="legal-layout">
        <aside className="legal-aside">
          <span className="legal-aside-kicker">YOUR CHOICE</span>
          <h2>Manage your account data.</h2>
          <p>Account deletion is available in the mobile app and by contacting our support team.</p>
          <div className="legal-aside-item"><Trash2 size={17}/> Permanent account deletion</div>
          <div className="legal-policy-links">
            <Link href="/pages/privacy">Privacy Policy <span>↗</span></Link>
            <Link href="/pages/terms">Terms of Service <span>↗</span></Link>
          </div>
        </aside>
        <article className="legal-content">
          <p className="legal-intro">You can request deletion at any time. We verify that the request comes from the account owner before deleting an account.</p>
          <section className="legal-section">
            <h2>1. Delete from the XEVRONA app</h2>
            <p>Sign in, then open Settings → Account &amp; Security → Delete Account. Confirm the request using the one-time code sent to your registered email address. Successful confirmation permanently deletes your customer account and associated profile information.</p>
          </section>
          <section className="legal-section">
            <h2>2. Request deletion by email</h2>
            <p>If you cannot access the app, email us from the email address registered to your XEVRONA account. Include “Account Deletion Request” in the subject. We may ask you to complete an identity check before processing the request.</p>
            <p><a href="mailto:support@xevrona.shop?subject=Account%20Deletion%20Request">Email XEVRONA Support</a></p>
            <p>Support: support@xevrona.shop</p>
          </section>
          <section className="legal-section">
            <h2>3. Data deleted</h2>
            <p>When deletion is completed, we remove the customer account, saved addresses, linked sign-in credentials, account activity records and customer push-notification registrations.</p>
          </section>
          <section className="legal-section">
            <h2>4. Records that may be retained</h2>
            <p>Order and payment records may be retained when required or permitted by law or for accounting, security and dispute handling. Minimum delivery details may remain on an open order until fulfillment is complete. For other retained orders, direct customer identifiers are removed or replaced where appropriate. Retained records are not used to keep an active customer account.</p>
          </section>
          <section className="legal-section">
            <h2>5. Questions</h2>
            <p>For help with an account deletion request, contact support@xevrona.shop. See our <Link href="/pages/privacy">Privacy Policy</Link> for more information about personal information and retention.</p>
          </section>
        </article>
      </div>
    </main>
  );
}
