import type { Metadata } from 'next';
import './globals.css';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { getSettings } from '@/lib/settings';
import { prisma } from '@/lib/prisma';
import { LocaleProvider } from '@/components/locale-provider';

const SITE_URL = 'https://xevrona.shop';
export const dynamic = 'force-dynamic';

export async function generateMetadata(): Promise<Metadata> {
  const s = await getSettings();
  const description = 'XEVRONA is a global multi-category online marketplace for shopping across fashion, electronics, home, lifestyle and everyday essentials.';
  return {
    metadataBase: new URL(SITE_URL), applicationName: 'XEVRONA',
    title: { default: 'XEVRONA — Global Online Marketplace', template: '%s | XEVRONA' },
    description,
    keywords: ['XEVRONA', 'XEVRONA shop', 'XEVRONA online shopping', 'global online marketplace', 'fashion', 'electronics', 'home and lifestyle'],
    icons: { icon: [{ url: '/favicon-48.png', sizes: '48x48', type: 'image/png' }, { url: '/favicon-96.png', sizes: '96x96', type: 'image/png' }, { url: '/favicon.ico', sizes: '16x16 32x32', type: 'image/x-icon' }], shortcut: ['/favicon.ico'], apple: [{ url: '/apple-touch-icon.png', sizes: '180x180' }] },
    robots: { index: false, follow: true, googleBot: { index: false, follow: true, 'max-image-preview': 'large', 'max-snippet': -1, 'max-video-preview': -1 } },
    openGraph: { type: 'website', url: SITE_URL, siteName: 'XEVRONA', title: 'XEVRONA — Global Online Marketplace', description, locale: 'en_US' },
    twitter: { card: 'summary_large_image', title: 'XEVRONA — Global Online Marketplace', description }, category: 'shopping',
  };
}

export default async function RootLayout({ children }: { children: React.ReactNode }) {
  const [s, announcementRows] = await Promise.all([
    getSettings(),
    prisma.setting.findMany({ where: { key: { in: ['announcementBn', 'announcementType', 'announcementLink', 'announcementEnabled'] } } }).catch((error) => { console.error('Announcement settings load failed', error); return []; }),
  ]);
  const announcementSettings = Object.fromEntries(announcementRows.map((row) => [row.key, row.value]));
  const announcementEnabled = announcementSettings.announcementEnabled !== 'false';
  const structuredData = {
    '@context': 'https://schema.org',
    '@graph': [
      { '@type': 'Organization', '@id': `${SITE_URL}/#organization`, name: 'XEVRONA', url: SITE_URL, email: s.email, telephone: s.phone, description: 'A global multi-category online marketplace.' },
      { '@type': 'WebSite', '@id': `${SITE_URL}/#website`, url: SITE_URL, name: 'XEVRONA', alternateName: ['XEVRONA Shop', 'XEVRONA Online Store'], publisher: { '@id': `${SITE_URL}/#organization` }, inLanguage: ['en', 'bn'] },
    ],
  };
  return (
    <html lang="en"><head><script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(structuredData).replace(/</g, '\\u003c') }} /></head>
      <body><LocaleProvider>
        <SiteHeader name={s.storeName} announcement={announcementEnabled ? s.announcement : ''} announcementBn={announcementSettings.announcementBn || ''} announcementType={announcementSettings.announcementType || 'INFO'} announcementLink={announcementSettings.announcementLink || ''} />
        <main>{children}</main><SiteFooter s={s} />
      </LocaleProvider></body>
    </html>
  );
}
