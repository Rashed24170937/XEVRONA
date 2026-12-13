import type { MetadataRoute } from 'next';

const SITE_URL = 'https://xevrona.shop';

const PUBLIC_BRAND_ASSETS = [
  '/',
  '/favicon.ico',
  '/favicon-48.png',
  '/favicon-96.png',
  '/apple-touch-icon.png',
];

export default function robots(): MetadataRoute.Robots {
  return {
    rules: [
      {
        userAgent: '*',
        allow: '/',
        disallow: ['/admin', '/superdomain', '/api', '/checkout', '/order', '/account'],
      },
      {
        userAgent: 'Googlebot',
        allow: PUBLIC_BRAND_ASSETS,
      },
      {
        userAgent: 'Googlebot-Image',
        allow: PUBLIC_BRAND_ASSETS,
      },
    ],
    sitemap: `${SITE_URL}/sitemap.xml`,
    host: SITE_URL,
  };
}
