'use client';
import Link from 'next/link';
import { taka } from '@/lib/format';
import { useLocale } from './locale-provider';

type P = { slug: string; name: string; price: number; comparePrice: number | null; images: string[]; badge: string | null; stock: number; availabilityLabel?: string; category?: { name: string } | null };

export function ProductCard({ p }: { p: P }) {
  const { t } = useLocale();
  const off = p.comparePrice && p.comparePrice > p.price ? Math.round(((p.comparePrice - p.price) / p.comparePrice) * 100) : 0;
  return (
    <Link href={`/products/${p.slug}`} className="product-card">
      <div className="product-image-wrap">
        {p.images[0] ? <img className="product-image" src={p.images[0]} alt={p.name} loading="lazy" /> : <div className="img-empty">{t("No image")}</div>}
        {(p.badge || off > 0) && <span className="product-badge">{p.badge || `-${off}%`}</span>}
        {(p.stock < 1 || p.availabilityLabel?.toLowerCase() === 'unavailable') && <span className="sold-out">{t("Sold out")}</span>}
        <span className="quick-view">{t("View details")}</span>
      </div>
      <div className="product-meta"><span>{p.category?.name || 'XEVRONA'}</span></div>
      <span className="product-name">{p.name}</span>
      <div className="price-line"><b>{taka(p.price)}</b>{off > 0 && <del>{taka(p.comparePrice!)}</del>}</div>
    </Link>
  );
}
