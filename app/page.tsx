import type { Metadata } from 'next';
import Link from 'next/link';
import { ArrowUpRight, Banknote, Headphones, ShieldCheck, Truck } from 'lucide-react';
import { prisma } from '@/lib/prisma';
import { ProductCard } from '@/components/product-card';
import { getSettings } from '@/lib/settings';
import { PremiumHeroSlider } from '@/components/premium-hero-slider';
import { LocaleText } from '@/components/locale-text';

export const metadata: Metadata = {
  alternates: { canonical: '/' },
  robots: { index: true, follow: true, googleBot: { index: true, follow: true } },
};

export default async function Home() {
  const s = await getSettings();
  const [featured, latest, categories] = await Promise.all([
    prisma.product.findMany({ where: { active: true, featured: true }, include: { category: true }, orderBy: { createdAt: 'desc' }, take: 6 }),
    prisma.product.findMany({ where: { active: true }, include: { category: true }, orderBy: { createdAt: 'desc' }, take: 6 }),
    prisma.category.findMany({ where: { image: { not: null } }, take: 4 }),
  ]);
  const list = featured.length ? featured : latest;

  return (
    <>
      <PremiumHeroSlider />

      <div className="trust-row">
        <div className="trust-item"><Banknote /> <LocaleText>Cash on Delivery</LocaleText></div>
        <div className="trust-item"><Truck /> <LocaleText>Nationwide Delivery</LocaleText></div>
        <div className="trust-item"><ShieldCheck /> <LocaleText>Secure Payment</LocaleText></div>
        <div className="trust-item"><Headphones /> Support: {s.phone}</div>
      </div>

      {categories.length > 0 && (
        <section className="section">
          <div className="section-head"><div><div className="section-kicker"><LocaleText>Categories</LocaleText></div><h2><LocaleText>Made for your taste</LocaleText></h2></div></div>
          <div className="category-grid">
            {categories.map((c) => (
              <Link key={c.id} href={`/shop?category=${c.slug}`} className="category-tile">
                <img src={c.image!} alt={c.name} loading="lazy" />
                <span className="category-title">{c.name}</span>
              </Link>
            ))}
          </div>
        </section>
      )}

      <section className="section" id="shop">
        <div className="section-head">
          <div><div className="section-kicker"><LocaleText>Curated</LocaleText></div><h2><LocaleText>Popular Products</LocaleText></h2></div>
          <Link href="/shop" className="text-link"><LocaleText>View all →</LocaleText></Link>
        </div>
        {list.length === 0 ? <p className="muted"><LocaleText>No products have been added yet.</LocaleText></p> : <div className="product-grid">{list.map((p) => <ProductCard key={p.id} p={p} />)}</div>}
      </section>

      <section className="story">
        <div className="story-image" />
        <div className="story-copy">
          <div className="section-kicker"><LocaleText>Our Promise</LocaleText></div>
          <h2><LocaleText>No compromise on quality,</LocaleText><br /><LocaleText>transparent on price.</LocaleText></h2>
          <p><LocaleText>Every product is verified before it is listed. You get updates from order to delivery, and if anything goes wrong, we are here for you.</LocaleText></p>
          <Link href="/pages/returns" className="text-link" style={{ alignSelf: 'flex-start', marginTop: 22 }}><LocaleText>Return Policy →</LocaleText></Link>
        </div>
      </section>
    </>
  );
}
