'use client';

import { useCallback, useEffect, useState } from 'react';
import Link from 'next/link';
import { ArrowLeft, ArrowRight, ArrowUpRight } from 'lucide-react';

const slides = [
  {
    slug: 'fashion',
    label: 'FASHION',
    title: 'Style that speaks\nwithout saying a word.',
    description: 'Discover timeless essentials and statement pieces selected for your everyday style.',
    image: 'https://images.unsplash.com/photo-1483985988355-763728e1935b?auto=format&fit=crop&w=3840&q=90',
    position: 'center 42%',
  },
  {
    slug: 'electronics',
    label: 'ELECTRONICS',
    title: 'Smarter choices.\nA better everyday.',
    description: 'Explore the technology and accessories that keep you connected to what matters.',
    image: 'https://images.unsplash.com/photo-1498049794561-7780e7231661?auto=format&fit=crop&w=3840&q=90',
    position: 'center',
  },
  {
    slug: 'cosmetics',
    label: 'COSMETICS',
    title: 'A little care.\nA lot of confidence.',
    description: 'Find your beauty essentials, self-care favourites and everyday rituals.',
    image: 'https://images.unsplash.com/photo-1596462502278-27bfdc403348?auto=format&fit=crop&w=3840&q=90',
    position: 'center 45%',
  },
  {
    slug: 'toys',
    label: 'TOYS',
    title: 'Big imagination.\nEndless little adventures.',
    description: 'Playful discoveries, creative fun and thoughtful picks for curious minds.',
    image: 'https://images.unsplash.com/photo-1558877385-81a1e6a2c4c8?auto=format&fit=crop&w=3840&q=90',
    position: 'center',
  },
  {
    slug: 'food',
    label: 'FOOD & GROCERY',
    title: 'Good food.\nGood days begin here.',
    description: 'Explore everyday pantry favourites and delicious finds for every table.',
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
      aria-label="Featured XEVRONA collections"
      onMouseEnter={() => setPaused(true)}
      onMouseLeave={() => setPaused(false)}
      onFocusCapture={() => setPaused(true)}
      onBlurCapture={(event) => {
        if (!event.currentTarget.contains(event.relatedTarget as Node | null)) setPaused(false);
      }}
    >
      <div className="premium-slide-image" key={slide.slug}>
        <img src={slide.image} alt="" fetchPriority={active === 0 ? 'high' : 'auto'} />
      </div>
      <div className="premium-slide-shade" />
      <div className="premium-slide-content" key={slide.slug + '-content'}>
        <div className="premium-slide-kicker"><span /> XEVRONA EXCLUSIVE <span /></div>
        <div className="premium-slide-category">{slide.label}</div>
        <h1>{slide.title.split('\n').map((line, index) => <span key={index}>{line}</span>)}</h1>
        <p>{slide.description}</p>
        <Link href={`/shop?category=${slide.slug}`} className="premium-slide-cta">
          Explore collection <ArrowUpRight size={17} />
        </Link>
      </div>
      <div className="premium-slide-controls">
        <div className="premium-slide-count"><strong>0{active + 1}</strong><span />0{slides.length}</div>
        <div className="premium-slide-dots" aria-label="Choose collection">
          {slides.map((item, index) => (
            <button
              key={item.slug}
              type="button"
              className={index === active ? 'active' : ''}
              aria-label={`Show ${item.label}`}
              aria-current={index === active ? 'true' : undefined}
              onClick={() => goTo(index)}
            />
          ))}
        </div>
        <div className="premium-slide-arrows">
          <button type="button" aria-label="Previous slide" onClick={() => goTo(active - 1)}><ArrowLeft size={18} /></button>
          <button type="button" aria-label="Next slide" onClick={() => goTo(active + 1)}><ArrowRight size={18} /></button>
        </div>
      </div>
      <div className="premium-slide-progress" key={active} />
    </section>
  );
}
