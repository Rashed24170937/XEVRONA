import Link from 'next/link';
import { notFound } from 'next/navigation';
import type { Metadata } from 'next';
import { LocaleText } from '@/components/locale-text';
import { ArrowRight, BadgeCheck, CreditCard, Headset, ShieldCheck, Truck, Globe2, Sparkles } from 'lucide-react';

export const metadata: Metadata = {
  title: 'About Us',
  description: 'Discover XEVRONA — a customer-first global marketplace built around authenticity, convenience and dependable service.',
};

const promises = [
  { icon: BadgeCheck, title: '100% Authentic Products', text: 'Every item is carefully sourced and quality-checked before it reaches you.' },
  { icon: CreditCard, title: 'Secure & Flexible Payments', text: 'Shop with confidence using trusted payment gateways, mobile banking, cards or Cash on Delivery where available.' },
  { icon: Truck, title: 'Fast & Reliable Delivery', text: 'We work with trusted logistics networks to help your orders arrive safely and on time.' },
  { icon: Headset, title: 'Dedicated Customer Support', text: 'Our support team is ready to help before and after your purchase.' },
];

export default async function AboutPage({ params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  if (slug !== 'about') notFound();

  return (
    <LocaleText><div className="about-page">
      <section className="about-hero">
        <div className="about-hero-inner">
          <div className="about-eyebrow"><Sparkles size={14} /> THE XEVRONA STORY</div>
          <h1>Shopping made<br /><em>simple. Trust</em> made essential.</h1>
          <p>Welcome to XEVRONA.shop — a modern marketplace built around the things that matter most: authenticity, convenience and confidence in every order.</p>
          <Link href="/shop" className="about-cta">Explore Our Collection <ArrowRight size={17} /></Link>
        </div>
        <div className="about-hero-mark"><span>X</span><small>QUALITY · TRUST · VALUE</small></div>
        <div className="about-hero-foot"><span>EST. WITH A CUSTOMER-FIRST VISION</span><span>01 / OUR STORY</span></div>
      </section>
      <section className="about-story">
        <div className="about-section-label">01 — OUR STORY</div>
        <div className="about-story-copy">
          <h2>A better way<br />to shop online.</h2>
          <div>
            <p className="about-lead">At XEVRONA, we believe online shopping should be simple, reliable and rewarding.</p>
            <p>XEVRONA.shop began with a clear goal: to bridge the gap between quality products and hassle-free online shopping. Over time, XEVRONA.shop has grown into a customer-first online destination committed to delivering value with every order.</p>
            <p>We are building a marketplace for modern shoppers who value authentic products, clear information, fair prices and service they can count on.</p>
          </div>
        </div>
      </section>
      <section className="about-promises">
        <div className="about-section-label">02 — THE XEVRONA DIFFERENCE</div>
        <div className="about-promise-heading"><h2>Good shopping<br />starts with trust.</h2><p>From product selection to the moment your order arrives, we focus on making every step feel clear and dependable.</p></div>
        <div className="about-promise-grid">
          {promises.map(({ icon: Icon, title, text }, i) => (
            <article className="about-promise-card" key={title}>
              <div className="about-card-top"><span>0{i + 1}</span><Icon size={23} strokeWidth={1.5} /></div>
              <h3>{title}</h3><p>{text}</p>
            </article>
          ))}
        </div>
      </section>
      <section className="about-mission">
        <div className="about-mission-icon"><Globe2 size={26} strokeWidth={1.4} /></div>
        <div className="about-section-label">03 — OUR MISSION</div>
        <h2>Quality within reach.<br /><em>Confidence in every order.</em></h2>
        <p>To make quality products accessible at fair prices while setting a standard for trust, transparency and customer satisfaction in e-commerce.</p>
      </section>
      <section className="about-contact">
        <div>
          <div className="about-section-label">04 — GET IN TOUCH</div>
          <h2>We’d love<br />to hear from you.</h2>
          <p>Questions, feedback or need a hand with an order? Our team is here to help.</p>
          <Link href="/shop" className="about-cta about-cta-light">Shop Now <ArrowRight size={17} /></Link>
        </div>
        <div className="about-contact-details">
          <a href="mailto:support@xevrona.shop"><span>Email</span><strong>support@xevrona.shop</strong><ArrowRight size={16} /></a>
          <a href="https://wa.me/8801818216451" target="_blank" rel="noreferrer"><span>Phone / WhatsApp</span><strong>+8801818216451</strong><ArrowRight size={16} /></a>
          <div><span>Address</span><strong>Hangzhou, Zhejiang, China</strong></div>
          <div className="about-contact-note"><ShieldCheck size={17} /> We’re committed to a more trusted shopping experience.</div>
        </div>
      </section>
    </div></LocaleText>
  );
}
