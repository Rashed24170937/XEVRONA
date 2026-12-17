import Link from 'next/link';
import type { Metadata } from 'next';
import { ArrowLeft, ShieldCheck } from 'lucide-react';

export const metadata: Metadata = {
  title: 'Privacy Policy | XEVRONA',
  description: 'Learn how XEVRONA uses and protects personal information when you browse, create an account or place an order.',
};

const sections = [
  { title: '1. Information We Handle', body: 'Depending on how you use the website, information may include your name, email address, phone number, account details, delivery address, order history, support messages and information needed to prevent fraud or protect the service. Payment details are handled through the payment method or provider presented at checkout; do not send full card details or passwords to customer support.' },
  { title: '2. How We Use Information', body: 'We use relevant information to create and manage accounts, process and deliver orders, communicate about purchases, respond to support requests, maintain website security, prevent misuse, improve our services and meet legal obligations.' },
  { title: '3. Sharing and Service Providers', body: 'Information may be shared only as reasonably needed with service providers supporting functions such as payment processing, delivery, hosting, authentication, security and customer support, or where disclosure is required by law. Those providers may process information under their own terms and applicable privacy requirements.' },
  { title: '4. Cookies and Technical Data', body: 'The website and its service providers may use cookies or similar technologies and technical logs to support essential website functions, account sessions, security and performance. You can manage cookies through your browser settings, although disabling some cookies may affect website features.' },
  { title: '5. Retention and Security', body: 'We retain information for as long as reasonably necessary for the purposes described in this policy, including order records, account administration, dispute handling, security and legal obligations. We use reasonable safeguards designed to protect information, but no internet transmission or storage system can be guaranteed to be completely secure.' },
  { title: '6. Your Choices and Requests', body: 'You may contact us to request access to, correction of, or deletion of personal information, subject to identity checks and records we are required or permitted to retain by law. You can also update certain account details through available account settings.' },
  { title: '7. Children', body: 'The website is not intended to invite children to provide personal information independently. If you believe a child has provided personal information without appropriate permission, contact us so we can review the request.' },
  { title: '8. International Processing', body: 'Depending on the location of our hosting and service providers, information may be processed in countries other than the country where you live. We take reasonable steps to use service providers and safeguards appropriate to the services involved and applicable legal requirements.' },
  { title: '9. Changes to This Policy', body: 'We may update this policy as our services or legal requirements change. The latest version will be published on this page with its updated date.' },
  { title: '10. Account Deletion', body: 'You can request permanent deletion of your XEVRONA customer account from Settings → Account & Security → Delete Account in the mobile app, or follow the instructions at https://xevrona.shop/account-deletion. We verify account ownership before processing deletion. Order and payment records may be retained where required or permitted by law or for accounting, security and dispute handling. Minimum delivery details may remain on an open order until fulfillment is complete; direct identifiers in other retained order records are removed or minimized where appropriate.' },\n  { title: '11. Contact', body: 'For privacy questions or requests, contact support@xevrona.shop or use the contact details shown on our website.' },
];

export default function PrivacyPolicyPage() {
  return (
    <main className="legal-page">
      <section className="legal-hero"><div className="legal-hero-inner">
        <Link href="/" className="legal-back"><ArrowLeft size={15} /> Back to Home</Link>
        <div className="legal-eyebrow"><ShieldCheck size={15} /> CUSTOMER INFORMATION</div>
        <h1>Privacy <em>Policy</em></h1>
        <p>How XEVRONA handles information when you use our website.</p>
        <span className="legal-updated">POLICY INFORMATION</span>
      </div></section>
      <div className="legal-layout">
        <aside className="legal-aside"><span className="legal-aside-kicker">YOUR PRIVACY</span><h2>Your information matters.</h2><p>This policy explains what information may be used and why.</p><div className="legal-aside-item"><ShieldCheck size={17}/> Information &amp; security</div><div className="legal-policy-links"><Link href="/pages/terms">Terms &amp; Conditions <span>↗</span></Link><Link href="/pages/shipping">Shipping Policy <span>↗</span></Link><Link href="/pages/returns">Returns &amp; Refunds <span>↗</span></Link></div></aside>
        <article className="legal-content">
          <p className="legal-intro">This Privacy Policy applies to your use of xevrona.shop, including browsing, account activity, purchases and customer support.</p>
          {sections.map(section => <section className="legal-section" key={section.title}><h2>{section.title}</h2><p>{section.body}</p></section>)}
          <div className="legal-thanks"><ShieldCheck size={18}/><p>Thank you for trusting <strong>XEVRONA</strong> with your shopping experience.</p></div>
        </article>
      </div>
    </main>
  );
}
