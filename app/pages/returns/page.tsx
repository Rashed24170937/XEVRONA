import Link from 'next/link';
import { LocaleText } from '@/components/locale-text';
import type { Metadata } from 'next';
import { ArrowLeft, RefreshCw } from 'lucide-react';

export const metadata: Metadata = {
  title: 'Returns & Refunds | XEVRONA',
  description: 'Read how to contact XEVRONA about cancellations, returns, exchanges and refunds.',
};

const sections = [
  { title: '1. Before Requesting a Return', body: 'Please check the product details and any product-specific conditions before ordering. Return eligibility can depend on the item, its condition, the reason for the request and applicable consumer law. Some products may be subject to restrictions for hygiene, safety, personalization or other legal reasons; any applicable restriction should be assessed for the specific product and order.' },
  { title: '2. How to Contact Us', body: 'To ask about a return, exchange or refund, contact support@xevrona.shop or use the contact details shown on our website. Include your order reference, the item concerned, the reason for your request and clear photos where the item is damaged, incorrect or materially different from its description. Please wait for instructions before sending an item back.' },
  { title: '3. Incorrect, Damaged or Faulty Items', body: 'If you receive an incorrect, damaged or faulty item, contact us promptly with your order details and supporting information. We will review the issue and explain the available resolution, which may include a replacement, exchange, repair where appropriate, or refund in accordance with applicable law and the circumstances of the order.' },
  { title: '4. Change of Mind', body: 'A change-of-mind return is not automatically available for every product or order. Contact us to check whether the item is eligible and what conditions apply. Nothing in this policy limits any mandatory cancellation or return right provided by applicable law.' },
  { title: '5. Item Condition and Packaging', body: 'Where a return is accepted, we may ask that the item be returned with its included parts, accessories and packaging, taking account of the reason for return and applicable legal rights. Do not send an item until our support team has provided return instructions.' },
  { title: '6. Cancellations', body: 'You may contact us to request cancellation as soon as possible. We will try to stop an order if it has not progressed too far in processing or dispatch, but cancellation may not be possible after dispatch. If an order cannot be cancelled, our return process may apply.' },
  { title: '7. Refund Method and Timing', body: 'If a refund is approved, we will explain the amount and method. Where possible, refunds are generally returned through the original payment method; alternative arrangements may be discussed where that is not possible or appropriate. The time for funds to appear can depend on the payment provider or bank. We will not state a fixed processing period unless it has been confirmed for the relevant payment method.' },
  { title: '8. Return Delivery Costs', body: 'Responsibility for return delivery costs depends on the reason for the return, the order circumstances and applicable law. Our support team will confirm the applicable arrangement before you send an item back.' },
  { title: '9. Consumer Rights', body: 'This policy is intended to explain our process and does not remove rights or remedies that cannot legally be excluded under applicable consumer protection law. If a mandatory legal right provides a different outcome, that right takes priority.' },
  { title: '10. Contact', body: 'For a return, exchange or refund request, contact support@xevrona.shop or use the contact details shown on our website. Please include your order reference.' },
];

export default function ReturnsPolicyPage() {
  return (
    <main className="legal-page">
      <section className="legal-hero"><div className="legal-hero-inner">
        <Link href="/" className="legal-back"><ArrowLeft size={15} /> <LocaleText>Back to Home</LocaleText></Link>
        <div className="legal-eyebrow"><RefreshCw size={15} /> <LocaleText>CUSTOMER SUPPORT</LocaleText></div>
        <h1>Returns &amp; <em>Refunds</em></h1>
        <p><LocaleText>What to do if an order is not quite right.</LocaleText></p>
        <span className="legal-updated"><LocaleText>RETURNS INFORMATION</LocaleText></span>
      </div></section>
      <div className="legal-layout">
        <aside className="legal-aside"><span className="legal-aside-kicker"><LocaleText>AFTER YOUR ORDER</LocaleText></span><h2><LocaleText>We’re here to help.</LocaleText></h2><p><LocaleText>Contact our team with your order reference before sending an item back.</LocaleText></p><div className="legal-aside-item"><RefreshCw size={17}/> <LocaleText>Returns &amp; refunds</LocaleText></div><div className="legal-policy-links"><Link href="/pages/shipping">Shipping Policy <span>↗</span></Link><Link href="/pages/privacy">Privacy Policy <span>↗</span></Link><Link href="/pages/terms">Terms &amp; Conditions <span>↗</span></Link></div></aside>
        <article className="legal-content">
          <p className="legal-intro"><LocaleText>We want you to feel confident shopping with XEVRONA. This page explains how to contact us and how return or refund requests are reviewed.</LocaleText></p>
          {sections.map(section => <section className="legal-section" key=<LocaleText>{section.title}</LocaleText>><h2><LocaleText>{section.title}</LocaleText></h2><p><LocaleText>{section.body}</LocaleText></p></section>)}
          <div className="legal-thanks"><RefreshCw size={18}/><p><LocaleText>Thank you for giving us the opportunity to help.</LocaleText></p></div>
        </article>
      </div>
    </main>
  );
}
