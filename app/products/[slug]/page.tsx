import Link from 'next/link';
import { notFound } from 'next/navigation';
import type { Metadata } from 'next';
import { prisma } from '@/lib/prisma';
import { taka } from '@/lib/format';
import { AddToCart } from '@/components/add-to-cart';
import { ProductCard } from '@/components/product-card';
import { LocaleText } from '@/components/locale-text';

const SITE_URL = 'https://xevrona.shop';
type Props = { params: Promise<{ slug: string }> };

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { slug } = await params;
  const p = await prisma.product.findUnique({ where: { slug } });
  if (!p || !p.active) {
    return { robots: { index: false, follow: true, googleBot: { index: false, follow: true } } };
  }

  const description = p.description?.trim().replace(/\s+/g, ' ').slice(0, 160)
    || `Shop ${p.name} at XEVRONA. Check product details, price and availability.`;
  const url = `${SITE_URL}/products/${p.slug}`;
  const images = p.images.slice(0, 4);

  return {
    title: p.name,
    description,
    alternates: { canonical: url },
    openGraph: {
      type: 'website',
      url,
      siteName: 'XEVRONA',
      title: p.name,
      description,
      images,
    },
    twitter: {
      card: images.length ? 'summary_large_image' : 'summary',
      title: p.name,
      description,
      images,
    },
    robots: { index: false, follow: true, googleBot: { index: false, follow: true, 'max-image-preview': 'large' } },
  };
}

export default async function ProductPage({ params }: Props) {
  const { slug } = await params;
  const p = await prisma.product.findUnique({ where: { slug }, include: { category: true } });
  if (!p || !p.active) notFound();
  const related = await prisma.product.findMany({ where: { active: true, id: { not: p.id }, categoryId: p.categoryId }, include: { category: true }, take: 3 });
  const off = p.comparePrice && p.comparePrice > p.price ? Math.round(((p.comparePrice - p.price) / p.comparePrice) * 100) : 0;
  const productUrl = `${SITE_URL}/products/${p.slug}`;
  const productImages = p.images.map((image) => image.startsWith('http') ? image : `${SITE_URL}${image.startsWith('/') ? '' : '/'}${image}`);
  const structuredData = {
    '@context': 'https://schema.org',
    '@type': 'Product',
    name: p.name,
    description: p.description || undefined,
    image: productImages.length ? productImages : undefined,
    category: p.category?.name || undefined,
    url: productUrl,
    offers: {
      '@type': 'Offer',
      url: productUrl,
      priceCurrency: 'BDT',
      price: String(p.price),
      availability: p.stock > 0 ? 'https://schema.org/InStock' : 'https://schema.org/OutOfStock',
    },
  };

  return (
    <div className="page-shell">
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(structuredData).replace(/</g, '\\u003c') }} />
      <div className="breadcrumbs"><Link href="/"><LocaleText>Home</LocaleText></Link> / <Link href="/shop"><LocaleText>Shop</LocaleText></Link> / {p.name}</div>
      <div className="detail-grid">
        <div className="gallery">
          {p.images[0] ? <img className="detail-image" src={p.images[0]} alt={p.name} /> : <div className="img-empty tall"><LocaleText>No image</LocaleText></div>}
          {p.images.length > 1 && <div className="thumbs">{p.images.slice(1, 5).map((src) => <img key={src} src={src} alt="" loading="lazy" />)}</div>}
        </div>
        <div className="detail-info">
          <div className="section-kicker">{p.category?.name || 'XEVRONA'}</div>
          <h1>{p.name}</h1>
          <div className="detail-price">{taka(p.price)} {off > 0 && <><del>{taka(p.comparePrice!)}</del> <span className="off">-{off}%</span></>}</div>
          {p.description && <p style={{ whiteSpace: 'pre-line' }}>{p.description}</p>}
          <div className="detail-note">{p.stock > 0 && p.availabilityLabel ? p.availabilityLabel : <LocaleText>Unavailable</LocaleText>} · {p.stock} <LocaleText>in stock</LocaleText></div>
          <AddToCart id={p.id} slug={p.slug} name={p.name} price={p.price} image={p.images[0] || ''} stock={p.availabilityLabel.toLowerCase() === 'unavailable' ? 0 : p.stock} />
          <div className="detail-note">✓ <LocaleText>Cash on delivery and online payment</LocaleText></div>
          <div className="detail-note">✓ <LocaleText>Delivery across Bangladesh</LocaleText></div>
        </div>
      </div>
      {related.length > 0 && (<><h2 className="sub-title" style={{ marginTop: 70 }}><LocaleText>You may also like</LocaleText></h2><div className="product-grid">{related.map((r) => <ProductCard key={r.id} p={r} />)}</div></>)}
    </div>
  );
}
