import type { MetadataRoute } from 'next';

const SITE_URL = 'https://xevrona.shop';
const PRIVATE_PATHS = ['/admin', '/super', '/superdomain', '/api', '/checkout', '/order', '/account'];
const BRAND_ASSETS = [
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
        disallow: PRIVATE_PATHS,
      },
      {
        userAgent: 'Googlebot',
        allow: ['/'],
        disallow: PRIVATE_PATHS,
      },
      {
        userAgent: 'Google-InspectionTool',
        allow: ['/'],
        disallow: PRIVATE_PATHS,
      },
      {
        userAgent: 'Googlebot-Image',
        allow: BRAND_ASSETS,
        disallow: PRIVATE_PATHS,
      },
    ],
    sitemap: \`${SITE_URL}/sitemap.xml\`,
    host: SITE_URL,
  };
}
