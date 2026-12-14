import Link from 'next/link';
import type { Metadata } from 'next';
import { ArrowUpRight, Sparkles } from 'lucide-react';
import { prisma } from '@/lib/prisma';
import { ProductCard } from '@/components/product-card';

export const metadata: Metadata = {
  title: 'New Arrivals',
  description: 'Discover the latest products newly added to XEVRONA.',
  alternates: { canonical: '/new-arrivals' },
};

export default async function NewArrivalsPage() {
  // Only products added in the last 30 days belong in New Arrivals.
  const cutoff = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);
  const products = await prisma.product.findMany({
    where: { active: true, createdAt: { gte: cutoff } },
    include: { category: true },
    orderBy: { createdAt: 'desc' },
    take: 48,
  });

  return (
    <main className="new-arrivals-page">
      <section className="new-arrivals-hero">
        <div className="new-arrivals-hero-inner">
          <div className="new-arrivals-eyebrow"><Sparkles size={15} /> THE LATEST EDIT</div>
          <h1>Just Arrived<span>.</span></h1>
          <p>Fresh finds, newly added. Explore the latest arrivals at XEVRONA, selected to bring something new to your everyday.</p>
          <div className="new-arrivals-hero-bottom">
            <span>NEW SEASON · NEW DISCOVERIES</span>
            <Link href="/shop">Explore all products <ArrowUpRight size={16} /></Link>
          </div>
        </div>
        <div className="new-arrivals-hero-mark" aria-hidden="true">X</div>
      </section>

      <section className="new-arrivals-content">
        <div className="new-arrivals-heading">
          <div>
            <div className="new-arrivals-kicker">FRESH TO XEVRONA</div>
            <h2>New Arrivals</h2>
            <p>Only products added in the last 30 days.</p>
          </div>
          <div className="new-arrivals-count"><strong>{products.length.toString().padStart(2, '0')}</strong><span>NEW<br />FINDS</span></div>
        </div>
        {products.length === 0 ? (
          <div className="new-arrivals-empty">
            <Sparkles size={25} />
            <h3>Something new is on its way.</h3>
            <p>There are no new arrivals just yet. Please check back soon.</p>
          </div>
        ) : (
          <div className="product-grid new-arrivals-grid">
            {products.map((p) => <ProductCard key={p.id} p={p} />)}
          </div>
        )}
      </section>
    </main>
  );
}
