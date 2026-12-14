import Link from 'next/link';
import { notFound } from 'next/navigation';
import type { Metadata } from 'next';
import { prisma } from '@/lib/prisma';
import { taka } from '@/lib/format';
import { AddToCart } from '@/components/add-to-cart';
import { ProductCard } from '@/components/product-card';

type Props = { params: Promise<{ slug: string }> };

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { slug } = await params;
  const p = await prisma.product.findUnique({ where: { slug } });
  if (!p) return {};
  return {
    title: p.name,
    description: p.description?.slice(0, 150),
    alternates: { canonical: `/products/${p.slug}` },
    openGraph: { images: p.images[0] ? [p.images[0]] : [] },
  };
}

export default async function ProductPage({ params }: Props) {
  const { slug } = await params;
  const p = await prisma.product.findUnique({ where: { slug }, include: { category: true } });
  if (!p || !p.active) notFound();
  const related = await prisma.product.findMany({ where: { active: true, id: { not: p.id }, categoryId: p.categoryId }, include: { category: true }, take: 3 });
  const off = p.comparePrice && p.comparePrice > p.price ? Math.round(((p.comparePrice - p.price) / p.comparePrice) * 100) : 0;

  return (
    <div className="page-shell">
      <div className="breadcrumbs"><Link href="/">Home</Link> / <Link href="/shop">Shop</Link> / {p.name}</div>
      <div className="detail-grid">
        <div className="gallery">
          {p.images[0] ? <img className="detail-image" src={p.images[0]} alt={p.name} /> : <div className="img-empty tall">No image</div>}
          {p.images.length > 1 && <div className="thumbs">{p.images.slice(1, 5).map((src) => <img key={src} src={src} alt="" loading="lazy" />)}</div>}
        </div>
        <div className="detail-info">
          <div className="section-kicker">{p.category?.name || 'XEVRONA'}</div>
          <h1>{p.name}</h1>
          <div className="detail-price">{taka(p.price)} {off > 0 && <><del>{taka(p.comparePrice!)}</del> <span className="off">-{off}%</span></>}</div>
          {p.description && <p style={{ whiteSpace: 'pre-line' }}>{p.description}</p>}
          <div className="detail-note">{p.stock > 0 && p.availabilityLabel ? p.availabilityLabel : 'Unavailable'} · {p.stock} in stock</div>
          <AddToCart id={p.id} slug={p.slug} name={p.name} price={p.price} image={p.images[0] || ''} stock={p.availabilityLabel.toLowerCase() === 'unavailable' ? 0 : p.stock} />
          <div className="detail-note">✓ Cash on delivery and online payment</div>
          <div className="detail-note">✓ Delivery across Bangladesh</div>
        </div>
      </div>
      {related.length > 0 && (<><h2 className="sub-title" style={{ marginTop: 70 }}>You may also like</h2><div className="product-grid">{related.map((r) => <ProductCard key={r.id} p={r} />)}</div></>)}
    </div>
  );
}
