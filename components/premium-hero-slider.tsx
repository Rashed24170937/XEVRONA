'use client';

import { useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import { ArrowLeft, ArrowRight, ArrowUpRight } from 'lucide-react';

const slides = [
  { slug: 'fashion', label: 'FASHION', image: 'https://images.unsplash.com/photo-1539109136881-3be0616acf4b?auto=format&fit=crop&w=1920&q=82', position: 'center 42%' },
  { slug: 'electronics', label: 'ELECTRONICS', image: 'https://images.unsplash.com/photo-1498049794561-7780e7231661?auto=format&fit=crop&w=1920&q=82', position: 'center' },
  { slug: 'cosmetics', label: 'COSMETICS', image: 'https://images.unsplash.com/photo-1596462502278-27bfdc403348?auto=format&fit=crop&w=1920&q=82', position: 'center 45%' },
  { slug: 'toys', label: 'TOYS', image: 'https://images.unsplash.com/photo-1566576912321-d58ddd7a6088?auto=format&fit=crop&w=1920&q=82', position: 'center' },
  { slug: 'food', label: 'FOOD & GROCERY', image: 'https://images.unsplash.com/photo-1542838132-92c53300491e?auto=format&fit=crop&w=1920&q=82', position: 'center' },
];

const AUTOPLAY_MS = 5500;
const SWIPE_THRESHOLD = 45;

export function PremiumHeroSlider() {
  const [active, setActive] = useState(0);
  const [paused, setPaused] = useState(false);
  const touchStart = useRef<number | null>(null);
  const slide = slides[active];

  const goTo = (index: number) => setActive((index + slides.length) % slides.length);
  const previous = () => goTo(active - 1);
  const next = () => goTo(active + 1);

  useEffect(() => {
    if (paused) return;
    const timer = window.setInterval(() => setActive((current) => (current + 1) % slides.length), AUTOPLAY_MS);
    return () => window.clearInterval(timer);
  }, [paused]);

  const handleTouchEnd = (event: React.TouchEvent<HTMLElement>) => {
    if (touchStart.current === null) return;
    const distance = event.changedTouches[0].clientX - touchStart.current;
    if (Math.abs(distance) >= SWIPE_THRESHOLD) distance < 0 ? next() : previous();
    touchStart.current = null;
  };

  return (
    <section
      className="premium-slider"
      aria-roledescription="carousel"
      aria-label="XEVRONA featured collections"
      onMouseEnter={() => setPaused(true)}
      onMouseLeave={() => setPaused(false)}
      onTouchStart={(event) => { touchStart.current = event.touches[0].clientX; }}
      onTouchEnd={handleTouchEnd}
      onTouchCancel={() => { touchStart.current = null; }}
    >
      <div className="premium-slide-viewport">
        <div className="premium-slide-track" style={{ transform: `translate3d(-${active * 20}%, 0, 0)` }}>
          {slides.map((item, index) => (
            <div className="premium-slide-panel" key={item.slug}>
              <img src={item.image} alt={item.label} style={{ objectPosition: item.position }} loading={index === 0 ? 'eager' : 'lazy'} fetchPriority={index === 0 ? 'high' : 'auto'} decoding="async" draggable={false} />
            </div>
          ))}
        </div>
      </div>
      <div className="premium-slide-shade" />
      <div className="premium-slide-content" key={`copy-${slide.slug}`}>
        <div className="premium-slide-kicker"><span /> XEVRONA EXCLUSIVE <span /></div>
        <h1><span>Everything you need.</span><span>All in one place.</span></h1>
        <p>Discover fashion, electronics, beauty, toys and everyday essentials — all brought together at XEVRONA.</p>
        <Link href={`/shop?category=${slide.slug}`} className="premium-slide-cta">Explore {slide.label} <ArrowUpRight size={17} /></Link>
      </div>
      <div className="premium-slide-controls">
        <div className="premium-slide-count"><strong>{String(active + 1).padStart(2, '0')}</strong><span />{String(slides.length).padStart(2, '0')}</div>
        <div className="premium-slide-dots" aria-label="Choose slide">
          {slides.map((item, index) => (
            <button key={item.slug} type="button" className={index === active ? 'active' : ''} aria-label={`Show ${item.label}`} aria-current={index === active ? 'true' : undefined} onClick={() => goTo(index)} />
          ))}
        </div>
        <div className="premium-slide-arrows">
          <button type="button" aria-label="Previous slide" onClick={previous}><ArrowLeft size={18} /></button>
          <button type="button" aria-label="Next slide" onClick={next}><ArrowRight size={18} /></button>
        </div>
      </div>
      <div className="premium-slide-progress" key={active} />
    </section>
  );
}
