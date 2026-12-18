import Link from 'next/link';
import type { Metadata } from 'next';
import { LocaleText } from '@/components/locale-text';
import { ArrowLeft, ShieldCheck, Scale, ShoppingBag, Truck, CreditCard, RefreshCw, Globe2 } from 'lucide-react';

export const metadata: Metadata = {
  title: 'Terms & Conditions | XEVRONA',
  description: 'Read the terms governing your use of XEVRONA, including orders, payments, delivery, returns and customer responsibilities.',
};

const sections = [
  { title: '1. About XEVRONA', body: <>XEVRONA is an e-commerce business offering products across multiple categories through <strong>xevrona.shop</strong>. At present, products are offered directly by XEVRONA. We may introduce independent third-party sellers in the future under additional Seller Terms and Marketplace Policies.</> },
  { title: '2. Acceptance of These Terms', body: <>By accessing the website, creating an account, or placing an order, you agree to these Terms & Conditions and the policies linked below. If you do not agree, please do not use the website. These terms do not limit consumer rights that cannot legally be excluded.</> },
  { title: '3. Accounts and Security', body: <>You must provide accurate, current information and keep your account credentials and verification codes confidential. You are responsible for activity carried out through your account, except where applicable law provides otherwise. Contact us promptly if you suspect unauthorized access.</> },
  { title: '4. Products and Availability', body: <>We make reasonable efforts to keep product descriptions, specifications, images and availability accurate. Colours may look different on different screens. Product availability can change, and an item in your cart is not reserved until an order is accepted.</> },
  { title: '5. Prices and Currency', body: <>Product base prices are maintained in Bangladeshi Taka (BDT/৳). If other currencies are displayed, they are indicative conversions and may differ from the amount charged by a payment provider or bank. Delivery charges, taxes and other applicable fees will be shown before you confirm your order where reasonably possible. We may correct genuine listing or pricing errors before accepting an order.</> },
  { title: '6. Orders and Acceptance', body: <>Submitting an order is an offer to purchase. An order is accepted when we confirm it through the website, email, or another stated channel. We may decline or cancel an order for legitimate reasons such as unavailability, an obvious pricing error, payment failure, suspected fraud, or delivery restrictions. If payment was collected, we will arrange an appropriate refund in accordance with applicable law and our Refund Policy.</> },
  { title: '7. Payments', body: <>Available payment methods are shown at checkout and may vary. You confirm that you are authorized to use the selected payment method. Payment processing may be provided by third parties and may be subject to their terms. Do not submit payment details belonging to another person without authorization.</> },
  { title: '8. Shipping and Delivery', body: <>Delivery availability, charges and estimated timeframes depend on the destination, product and delivery provider. Any delivery estimate is an estimate unless expressly guaranteed. You are responsible for entering a complete and accurate delivery address. Customs duties, import taxes and destination fees, where applicable, will be allocated and disclosed as required by law and the checkout information.</> },
  { title: '9. Cancellations', body: <>You may request cancellation before an order reaches a stage where it can no longer reasonably be stopped. Once dispatched, you may need to use the return process. We may cancel an order for legitimate operational, payment, security or legal reasons and will handle any payment collected in accordance with our Refund Policy and applicable law.</> },
  { title: '10. Returns, Exchanges and Refunds', body: <>Returns, exchanges and refunds are governed by our <Link href="/pages/returns">Returns & Refunds Policy</Link>. Eligibility, timelines and procedures may depend on the product and reason for the request. Nothing in these terms removes mandatory rights available under applicable consumer law.</> },
  { title: '11. Privacy', body: <>We use personal information to manage accounts, process orders and payments, arrange delivery, provide support, protect the platform and meet legal obligations. Our <Link href="/pages/privacy">Privacy Policy</Link> explains how personal information is handled.</> },
  { title: '12. Acceptable Use', body: <>You must not use XEVRONA for unlawful activity, submit fraudulent orders or payments, impersonate another person, attempt unauthorized access, interfere with website operation, upload malicious code, or misuse another person's information.</> },
  { title: '13. Intellectual Property', body: <>Unless stated otherwise, XEVRONA branding, website design, original text and other original materials are protected by applicable intellectual property laws. You may not copy or commercially use them without permission. Third-party marks and product materials remain the property of their respective owners.</> },
  { title: '14. Third-Party Services', body: <>We may rely on independent payment, delivery, analytics, authentication and other service providers. Their services may be subject to separate terms. This section does not exclude responsibilities that the law places on XEVRONA.</> },
  { title: '15. Liability', body: <>To the extent permitted by applicable law, XEVRONA is not responsible for indirect or consequential losses arising from use of the website. Nothing in these terms excludes or limits liability, remedies or consumer rights where doing so is prohibited by law.</> },
  { title: '16. Complaints and Disputes', body: <>Please contact our support team first so we can review and try to resolve your concern. If a dispute cannot be resolved informally, it may be referred to the competent authorities or courts in accordance with applicable law.</> },
  { title: '17. Governing Law', body: <>These Terms & Conditions are governed by the laws of Bangladesh, subject to mandatory consumer protection and other legal requirements that apply to the customer. Nothing here prevents a customer from relying on mandatory protections available in their place of residence.</> },
  { title: '18. Changes to These Terms', body: <>We may update these terms when necessary. The revised version will be published on this page with an updated date. Where required by law, we will provide notice or obtain renewed consent for material changes.</> },
  { title: '19. Future Marketplace Services', body: <>XEVRONA currently sells products directly. If independent third-party sellers are introduced, we will publish additional terms covering seller onboarding and verification, seller responsibilities, listings, fulfilment, commissions, payments, returns and dispute handling before those marketplace services begin.</> },
  { title: '20. Contact', body: <>For questions or complaints, contact us at <a href="mailto:support@xevrona.shop">support@xevrona.shop</a> or <a href="https://wa.me/8801818216451" target="_blank" rel="noreferrer">+8801818216451 (WhatsApp)</a>. Website: <a href="https://xevrona.shop">xevrona.shop</a>.</> },
];

export default function TermsPage() {
  return (
    <LocaleText><main className="legal-page">
      <section className="legal-hero">
        <div className="legal-hero-inner">
          <Link href="/" className="legal-back"><ArrowLeft size={15} /> Back to Home</Link>
          <div className="legal-eyebrow"><ShieldCheck size={15} /> CUSTOMER INFORMATION</div>
          <h1>Terms &amp; <em>Conditions</em></h1>
          <p>Clear, transparent guidelines for shopping with XEVRONA.</p>
          <span className="legal-updated">LAST UPDATED · 13 DECEMBER 2026</span>
        </div>
        <div className="legal-hero-seal"><Scale size={42} strokeWidth={1}/><span>XEVRONA</span></div>
      </section>
      <div className="legal-layout">
        <aside className="legal-aside">
          <span className="legal-aside-kicker">YOUR GUIDE</span>
          <h2>Shopping with confidence.</h2>
          <p>Please review these terms before placing an order.</p>
          <div className="legal-aside-item"><ShoppingBag size={17}/> Orders &amp; products</div>
          <div className="legal-aside-item"><CreditCard size={17}/> Pricing &amp; payments</div>
          <div className="legal-aside-item"><Truck size={17}/> Shipping &amp; returns</div>
          <div className="legal-aside-item"><Globe2 size={17}/> Bangladesh law</div>
          <div className="legal-policy-links">
            <Link href="/pages/privacy">Privacy Policy <span>↗</span></Link>
            <Link href="/pages/shipping">Shipping Policy <span>↗</span></Link>
            <Link href="/pages/returns">Returns &amp; Refunds <span>↗</span></Link>
          </div>
        </aside>
        <article className="legal-content">
          <p className="legal-intro">Welcome to XEVRONA. These Terms &amp; Conditions explain the rules that apply when you browse our website, create an account or shop with us.</p>
          {sections.map((section) => <section className="legal-section" key={section.title}><h2>{section.title}</h2><p>{section.body}</p></section>)}
          <div className="legal-thanks"><RefreshCw size={18}/><p>Thank you for choosing <strong>XEVRONA</strong>.<br/><span>Shop Smart. Shop Globally. Shop XEVRONA.</span></p></div>
        </article>
      </div>
    </main></LocaleText>
  );
}
