import Link from 'next/link';
import type { Metadata } from 'next';
import { ArrowUpRight, Sparkles } from 'lucide-react';
import { prisma } from '@/lib/prisma';
import { ProductCard } from '@/components/product-card';
import { LocaleText } from '@/components/locale-text';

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
          <div className="new-arrivals-eyebrow"><Sparkles size={15} /> <LocaleText>THE LATEST EDIT</LocaleText></div>
          <h1><LocaleText>Just Arrived.</LocaleText></h1>
          <p><LocaleText>Fresh finds, newly added. Explore the latest arrivals at XEVRONA, selected to bring something new to your everyday.</LocaleText></p>
          <div className="new-arrivals-hero-bottom">
            <span><LocaleText>NEW SEASON · NEW DISCOVERIES</LocaleText></span>
            <Link href="/shop"><LocaleText>Explore all products</LocaleText> <ArrowUpRight size={16} /></Link>
          </div>
        </div>
        <div className="new-arrivals-hero-mark" aria-hidden="true">X</div>
      </section>

      <section className="new-arrivals-content">
        <div className="new-arrivals-heading">
          <div>
            <div className="new-arrivals-kicker"><LocaleText>FRESH TO XEVRONA</LocaleText></div>
            <h2><LocaleText>New Arrivals</LocaleText></h2>
            <p><LocaleText>Only products added in the last 30 days.</LocaleText></p>
          </div>
          <div className="new-arrivals-count"><strong>{products.length.toString().padStart(2, '0')}</strong><span><LocaleText>NEW FINDS</LocaleText></span></div>
        </div>
        {products.length === 0 ? (
          <div className="new-arrivals-empty">
            <Sparkles size={25} />
            <h3><LocaleText>Something new is on its way.</LocaleText></h3>
            <p><LocaleText>There are no new arrivals just yet. Please check back soon.</LocaleText></p>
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
