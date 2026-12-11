'use client';

import { useCallback, useEffect, useState } from 'react';
import Link from 'next/link';
import { ArrowLeft, ArrowRight, ArrowUpRight } from 'lucide-react';

const slides = [
  {
    slug: 'fashion',
    label: 'FASHION',
    image: 'https://images.unsplash.com/photo-1483985988355-763728e1935b?auto=format&fit=crop&w=3840&q=90',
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
    label: 'TOYS',
    image: 'https://images.unsplash.com/photo-1558877385-81a1e6a2c4c8?auto=format&fit=crop&w=3840&q=90',
    position: 'center',
  },
  {
    slug: 'food',
    label: 'FOOD & GROCERY',
    image: 'https://images.unsplash.com/photo-1542838132-92c53300491e?auto=format&fit=crop&w=3840&q=90',
    position: 'center',
  },
];

const AUTOPLAY_MS = 5000;

export function PremiumHeroSlider() {
  const [active, setActive] = useState(0);
  const [paused, setPaused] = useState(false);
  const goTo = useCallback((index: number) => {
    setActive((index + slides.length) % slides.length);
  }, []);

  useEffect(() => {
    if (paused) return;
    const timer = window.setInterval(() => {
      setActive((current) => (current + 1) % slides.length);
    }, AUTOPLAY_MS);
    return () => window.clearInterval(timer);
  }, [paused]);

  const slide = slides[active];

  return (
    <section
      className="premium-slider"
      aria-roledescription="carousel"
      aria-label="XEVRONA featured collections"
      onMouseEnter={() => setPaused(true)}
      onMouseLeave={() => setPaused(false)}
      onFocusCapture={() => setPaused(true)}
      onBlurCapture={(event) => {
        if (!event.currentTarget.contains(event.relatedTarget as Node | null)) setPaused(false);
      }}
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
      <div className="premium-slide-controls">
        <div className="premium-slide-count"><strong>0{active + 1}</strong><span />0{slides.length}</div>
        <div className="premium-slide-dots" aria-label="Choose background image">
          {slides.map((item, index) => (
            <button
              key={item.slug}
              type="button"
              className={index === active ? 'active' : ''}
              aria-label={`Show ${item.label} background`}
              aria-current={index === active ? 'true' : undefined}
              onClick={() => goTo(index)}
            />
          ))}
        </div>
        <div className="premium-slide-arrows">
          <button type="button" aria-label="Previous background" onClick={() => goTo(active - 1)}><ArrowLeft size={18} /></button>
          <button type="button" aria-label="Next background" onClick={() => goTo(active + 1)}><ArrowRight size={18} /></button>
        </div>
      </div>
      <div className="premium-slide-progress" key={active} />
    </section>
  );
}
