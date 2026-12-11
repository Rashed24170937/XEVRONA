import Link from 'next/link';
import { ArrowUpRight, Banknote, Headphones, ShieldCheck, Truck } from 'lucide-react';
import { prisma } from '@/lib/prisma';
import { ProductCard } from '@/components/product-card';
import { getSettings } from '@/lib/settings';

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
      <section className="hero">
        <div className="hero-content">
          <div className="eyebrow">Premium Collection</div>
          <h1>Things you love,<br />discovered anew.</h1>
          <p>{s.tagline}. Safe delivery across Bangladesh, with cash on delivery and online payment options.</p>
          <Link href="/shop" className="button button-light">View Collection <ArrowUpRight size={15} /></Link>
        </div>
      </section>

      <div className="trust-row">
        <div className="trust-item"><Banknote /> Cash on Delivery</div>
        <div className="trust-item"><Truck /> Nationwide Delivery</div>
        <div className="trust-item"><ShieldCheck /> Secure Payment</div>
        <div className="trust-item"><Headphones /> Support: {s.phone}</div>
      </div>

      {categories.length > 0 && (
        <section className="section">
          <div className="section-head"><div><div className="section-kicker">Categories</div><h2>Made for your taste</h2></div></div>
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
          <div><div className="section-kicker">Curated</div><h2>Popular Products</h2></div>
          <Link href="/shop" className="text-link">View all →</Link>
        </div>
        {list.length === 0 ? <p className="muted">No products have been added yet.</p> : <div className="product-grid">{list.map((p) => <ProductCard key={p.id} p={p} />)}</div>}
      </section>

      <section className="story">
        <div className="story-image" />
        <div className="story-copy">
          <div className="section-kicker">Our Promise</div>
          <h2>No compromise on quality,<br />transparent on price.</h2>
          <p>Every product is verified before it is listed. You get updates from order to delivery, and if anything goes wrong, we are here for you.</p>
          <Link href="/pages/returns" className="text-link" style={{ alignSelf: 'flex-start', marginTop: 22 }}>Return Policy →</Link>
        </div>
      </section>
    </>
  );
}
