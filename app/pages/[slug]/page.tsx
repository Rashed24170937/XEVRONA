import { notFound } from 'next/navigation';
import type { Metadata } from 'next';
import { getSettings } from '@/lib/settings';

// ⚠️ These are generic templates. Before going live, adapt them to your own business rules and consult a lawyer if needed.
const pages: Record<string, { title: string; body: string[] }> = {
  about: { title: 'About Us', body: ['XEVRONA is an online shop that delivers carefully selected quality products across Bangladesh.', 'Our goal is to offer transparent prices, secure payment and a hassle-free shopping experience.'] },
  shipping: { title: 'Delivery Information', body: ['Delivery usually takes 1–3 business days inside Dhaka and 3–5 business days outside Dhaka.', 'The delivery charge is shown on the checkout page. You will be informed by phone or email once the order is confirmed.'] },
  returns: { title: 'Returns & Refunds', body: ['If you receive a wrong, defective or damaged product, let us know within 3 days of receiving it.', 'If a return is approved, money paid online will be refunded through the same method or to bKash/Nagad. Update the refund timeline and conditions here according to your business policy.'] },
  privacy: { title: 'Privacy Policy', body: ['We collect your name, phone number, address and email to process orders and deliver them. This information is not sold to third parties.', 'Card or mobile banking details for online payments are not stored on our servers; they are processed on the payment gateway secure page.'] },
  terms: { title: 'Terms & Conditions', body: ['By placing an order on this site you accept our policies. Product prices and stock may change.', 'We reserve the right to cancel an order due to incorrect information or impossible delivery; in that case any money paid will be refunded.'] },
};

export async function generateMetadata({ params }: { params: Promise<{ slug: string }> }): Promise<Metadata> {
  const { slug } = await params;
  return { title: pages[slug]?.title };
}

export default async function InfoPage({ params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  const page = pages[slug];
  if (!page) notFound();
  const s = await getSettings();
  return (
    <div className="page-shell" style={{ maxWidth: 760 }}>
      <h1 className="page-title">{page.title}</h1>
      {page.body.map((t, i) => <p key={i} className="prose">{t}</p>)}
      <p className="muted">Contact: {s.phone} · {s.email}</p>
    </div>
  );
}
