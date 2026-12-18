import Link from 'next/link';
import { LocaleText } from '@/components/locale-text';
import type { Metadata } from 'next';
import { ArrowLeft, Truck } from 'lucide-react';

export const metadata: Metadata = {
  title: 'Shipping & Delivery | XEVRONA',
  description: 'Understand delivery availability, shipping charges, order processing and tracking at XEVRONA.',
};

const sections = [
  { title: '1. Delivery Availability', body: 'Delivery options depend on the destination, product, stock availability and the delivery services available for your order. The destinations and options available to you will be shown during checkout or confirmed by our support team.' },
  { title: '2. Delivery Charges', body: 'Any applicable delivery charge is shown before you confirm your order. Charges may vary according to the delivery destination, order and delivery service. Please review the checkout total before placing an order.' },
  { title: '3. Processing and Estimated Delivery', body: 'Orders are prepared after acceptance and any required payment or order verification. Estimated delivery information, where available, is an estimate and may change due to stock checks, address verification, courier operations, weather, public holidays or other circumstances outside our reasonable control. We do not promise a delivery date unless it is expressly confirmed as guaranteed.' },
  { title: '4. Address and Contact Details', body: 'Please provide a complete and accurate delivery address and a reachable phone number. If an address or contact detail needs to be corrected, contact support as soon as possible. Changes may not be possible after an order has been dispatched.' },
  { title: '5. Tracking and Delivery Attempts', body: 'Where tracking is available, use the tracking information or order details provided by XEVRONA. Courier delivery attempts and handover procedures may vary by location and delivery provider. If tracking does not update or an order appears delayed, contact our support team with your order reference.' },
  { title: '6. Delays, Failed Delivery and Damaged Parcels', body: 'If delivery is delayed, unsuccessful, or a parcel arrives visibly damaged, contact us promptly and provide your order reference and relevant details. We will review the matter with the delivery provider and explain the available next steps.' },
  { title: '7. Returns and Refunds', body: 'If you need to return an item after delivery, review our Returns & Refunds Policy. Delivery charges and refund treatment will be assessed according to the order details, the reason for the return and applicable law.' },
  { title: '8. Contact', body: 'For delivery questions, contact support@xevrona.shop or use the contact details shown on our website. Please include your order reference so we can assist.' },
];

export default function ShippingPolicyPage() {
  return (
    <main className="legal-page">
      <section className="legal-hero"><div className="legal-hero-inner">
        <Link href="/" className="legal-back"><ArrowLeft size={15} /> <LocaleText>Back to Home</LocaleText></Link>
        <div className="legal-eyebrow"><Truck size={15} /> <LocaleText>ORDER INFORMATION</LocaleText></div>
        <h1>Shipping &amp; <em>Delivery</em></h1>
        <p><LocaleText>Helpful information about getting your XEVRONA order to you.</LocaleText></p>
        <span className="legal-updated"><LocaleText>DELIVERY INFORMATION</LocaleText></span>
      </div></section>
      <div className="legal-layout">
        <aside className="legal-aside"><span className="legal-aside-kicker"><LocaleText>ORDER DELIVERY</LocaleText></span><h2><LocaleText>From checkout to your door.</LocaleText></h2><p><LocaleText>Review delivery options and charges before confirming an order.</LocaleText></p><div className="legal-aside-item"><Truck size={17}/> <LocaleText>Delivery information</LocaleText></div><div className="legal-policy-links"><Link href="/pages/returns">Returns &amp; Refunds <span>↗</span></Link><Link href="/pages/privacy">Privacy Policy <span>↗</span></Link><Link href="/pages/terms">Terms &amp; Conditions <span>↗</span></Link></div></aside>
        <article className="legal-content">
          <p className="legal-intro"><LocaleText>XEVRONA aims to make order delivery clear and dependable. The exact options, charges and estimates can vary by product and destination.</LocaleText></p>
          {sections.map(section => <section className="legal-section" key=<LocaleText>{section.title}</LocaleText>><h2><LocaleText>{section.title}</LocaleText></h2><p><LocaleText>{section.body}</LocaleText></p></section>)}
          <div className="legal-thanks"><Truck size={18}/><p><LocaleText>Thank you for shopping with </LocaleText><strong>XEVRONA</strong>.</p></div>
        </article>
      </div>
    </main>
  );
}
