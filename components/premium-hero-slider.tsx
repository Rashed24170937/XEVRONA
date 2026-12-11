'use client';

import { useEffect, useState } from 'react';
import Link from 'next/link';
import { ArrowUpRight } from 'lucide-react';

const slides = [
  {
    slug: 'fashion',
    label: 'FASHION',
    image: 'https://images.unsplash.com/photo-1483985988355-763728e1935b?auto=format&fit=crop&w=2560&q=95',
    position: 'center 42%',
  },
  {
    slug: 'electronics',
    label: 'ELECTRONICS',
    image: 'https://images.unsplash.com/photo-1498049794561-7780e7231661?auto=format&fit=crop&w=3840&q=90',
    position: 'center',
  },
  {
    slug: 'cosmetics',
    label: 'COSMETICS',
    image: 'https://images.unsplash.com/photo-1596462502278-27bfdc403348?auto=format&fit=crop&w=3840&q=90',
    position: 'center 45%',
  },
  {
    slug: 'toys',
    label: 'FASHION',
    image: 'https://images.unsplash.com/photo-1483985988355-763728e1935b?auto=format&fit=crop&w=2560&q=95',
    position: 'center 42%',
  },
  {
    slug: 'food',
    label: 'FOOD & GROCERY',
    image: 'https://images.unsplash.com/photo-1542838132-92c53300491e?auto=format&fit=crop&w=3840&q=90',
    position: 'center',
  },
];

const AUTOPLAY_MS = 5500;

export function PremiumHeroSlider() {
  const [active, setActive] = useState(0);
  useEffect(() => {
    const timer = window.setInterval(() => {
      setActive((current) => (current + 1) % slides.length);
    }, AUTOPLAY_MS);
    return () => window.clearInterval(timer);
  }, []);

  const slide = slides[active];

  return (
    <section
      className="premium-slider"
      aria-roledescription="carousel"
      aria-label="XEVRONA featured collections"
    >
      <div className="premium-slide-image" key={slide.slug}>
        <img
          src={slide.image}
          alt=""
          style={{ objectPosition: slide.position }}
          fetchPriority={active === 0 ? 'high' : 'auto'}
        />
      </div>
      <div className="premium-slide-shade" />
      <div className="premium-slide-content">
        <div className="premium-slide-kicker"><span /> XEVRONA EXCLUSIVE <span /></div>
        <h1>
          <span>Everything you need.</span>
          <span>All in one place.</span>
        </h1>
        <p>Discover fashion, electronics, beauty, toys and everyday essentials — all brought together at XEVRONA.</p>
        <Link href="/shop" className="premium-slide-cta">
          Explore XEVRONA <ArrowUpRight size={17} />
        </Link>
      </div>
    </section>
  );
}
