import type { MetadataRoute } from 'next';

const SITE_URL = 'https://xevrona.shop';

export default function sitemap(): MetadataRoute.Sitemap {
  // Only these two public URLs are intentionally submitted for search indexing.
  return [
    { url: SITE_URL, changeFrequency: 'daily', priority: 1 },
    { url: `${SITE_URL}/shop`, changeFrequency: 'daily', priority: 0.9 },
  ];
}
