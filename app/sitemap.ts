import type { MetadataRoute } from 'next';
import { prisma } from '@/lib/prisma';

export const dynamic = 'force-dynamic';

export default async function sitemap(): Promise<MetadataRoute.Sitemap> {
  const site = (process.env.NEXT_PUBLIC_SITE_URL || 'http://localhost:3000').replace(/\/$/, '');
  const products = await prisma.product.findMany({ where: { active: true }, select: { slug: true, updatedAt: true } }).catch(() => []);
  return [
    { url: site, lastModified: new Date() },
    { url: `${site}/shop`, lastModified: new Date() },
    ...products.map((p) => ({ url: `${site}/products/${p.slug}`, lastModified: p.updatedAt })),
  ];
}
