'use client';
import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { Minus, Plus, ShoppingBag } from 'lucide-react';
import { useCart } from './cart-store';

type Props = { id: string; slug: string; name: string; price: number; image: string; stock: number };

export function AddToCart(p: Props) {
  const [qty, setQty] = useState(1);
  const [added, setAdded] = useState(false);
  const { add } = useCart();
  const router = useRouter();

  if (p.stock < 1) return <button className="button button-dark add-button" disabled>Sold out</button>;

  const item = { id: p.id, slug: p.slug, name: p.name, price: p.price, image: p.image, stock: p.stock };
  return (
    <div className="buy-box">
      <div className="qty">
        <button type="button" onClick={() => setQty(Math.max(1, qty - 1))} aria-label="Decrease"><Minus size={14} /></button>
        <span>{qty}</span>
        <button type="button" onClick={() => setQty(Math.min(p.stock, 100, qty + 1))} aria-label="Increase"><Plus size={14} /></button>
        <small>{p.stock <= 5 ? `Only ${p.stock} left` : 'In stock'}</small>
      </div>
      <div className="buy-actions">
        <button className="button button-outline" onClick={() => { add(item, qty); setAdded(true); setTimeout(() => setAdded(false), 1600); }}>
          <ShoppingBag size={15} /> {added ? 'Added ✓' : 'Add to Cart'}
        </button>
        <button className="button button-dark" onClick={() => { add(item, qty); router.push('/checkout'); }}>Buy Now</button>
      </div>
    </div>
  );
}
