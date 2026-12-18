import Link from 'next/link';
import type { Metadata } from 'next';
import { prisma } from '@/lib/prisma';
import { ProductCard } from '@/components/product-card';
import { LocaleText } from '@/components/locale-text';

export const metadata: Metadata = {
  title: 'All Products',
  alternates: { canonical: '/shop' },
  robots: { index: true, follow: true, googleBot: { index: true, follow: true } },
};

export default async function Shop({ searchParams }: { searchParams: Promise<Record<string, string | undefined>> }) {
  const sp = await searchParams;
  const q = sp.q?.trim().slice(0, 100);
  const category = sp.category;
  const orderBy = sp.sort === 'low' ? { price: 'asc' as const } : sp.sort === 'high' ? { price: 'desc' as const } : { createdAt: 'desc' as const };

  const [products, categories] = await Promise.all([
    prisma.product.findMany({
      where: { active: true, ...(q ? { name: { contains: q, mode: 'insensitive' } } : {}), ...(category ? { category: { slug: category } } : {}) },
      select: { id: true, slug: true, name: true, price: true, comparePrice: true, images: true, badge: true, stock: true, availabilityLabel: true, category: { select: { name: true } } },
      orderBy,
      take: 48,
    }),
    prisma.category.findMany({ orderBy: { name: 'asc' } }),
  ]);

  return (
    <div className="page-shell wide">
      <h1 className="page-title"><LocaleText>All Products</LocaleText></h1>
      <form className="filters" action="/shop">
        <input className="field" name="q" defaultValue={q} placeholder="Search products…" />
        <select className="field" name="sort" defaultValue={sp.sort || ''}>
          <option value=""><LocaleText>Newest first</LocaleText></option><option value="low"><LocaleText>Price: low to high</LocaleText></option><option value="high"><LocaleText>Price: high to low</LocaleText></option>
        </select>
        {category && <input type="hidden" name="category" value={category} />}
        <button className="button button-dark">Search</button>
      </form>
      <div className="chips">
        <Link href="/shop" className={!category ? 'on' : ''}><LocaleText>All</LocaleText></Link>
        {categories.map((c) => <Link key={c.id} href={`/shop?category=${c.slug}`} className={category === c.slug ? 'on' : ''}>{c.name}</Link>)}
      </div>
      {products.length === 0 ? <p className="muted" style={{ padding: '40px 0' }}><LocaleText>No products found.</LocaleText></p> : <div className="product-grid">{products.map((p) => <ProductCard key={p.id} p={p} />)}</div>}
    </div>
  );
}
