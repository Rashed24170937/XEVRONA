import type { MetadataRoute } from 'next';

const SITE_URL = 'https://xevrona.shop';

export default function robots(): MetadataRoute.Robots {
  return {
    rules: [
      { userAgent: '*', allow: '/', disallow: ['/admin', '/superdomain', '/api', '/checkout', '/order', '/account'] },
      { userAgent: 'Googlebot', allow: '/' },
    ],
    sitemap: `${SITE_URL}/sitemap.xml`,
    host: SITE_URL,
  };
}
