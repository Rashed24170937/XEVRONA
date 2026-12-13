'use client';
import Link from 'next/link';
import { Trash2 } from 'lucide-react';
import { useEffect, useState } from 'react';
import { useCart } from './cart-store';
import { taka } from '@/lib/format';

function CartQuantityEditor({ qty, stock, onCommit }: { qty: number; stock: number; onCommit: (qty: number) => void }) {
  const [draft, setDraft] = useState(String(qty));
  useEffect(() => setDraft(String(qty)), [qty]);
  const commit = () => {
    const parsed = Number.parseInt(draft, 10);
    const next = Number.isFinite(parsed) ? Math.max(1, Math.min(parsed, stock, 100)) : qty;
    onCommit(next);
    setDraft(String(next));
  };
  return (
    <input
      aria-label="Quantity"
      type="number"
      inputMode="numeric"
      min={1}
      max={Math.min(stock, 100)}
      value={draft}
      onChange={(event) => setDraft(event.target.value)}
      onBlur={commit}
      onKeyDown={(event) => { if (event.key === 'Enter') event.currentTarget.blur(); }}
      onFocus={(event) => event.currentTarget.select()}
      style={{ width: 48, height: 30, border: '1px solid #ddd', borderLeft: 0, borderRight: 0, borderRadius: 0, textAlign: 'center', font: 'inherit', outlineOffset: 2 }}
    />
  );
}
export function CartView() {
  const { items, ready, setQty, remove, subtotal } = useCart();
  if (!ready) return <div className="empty-state"><p className="muted">Loading…</p></div>;
  if (items.length === 0)
    return (
      <div className="empty-state">
        <h1>Your cart is empty</h1>
        <p className="muted">Add your favourite products to the cart.</p>
        <Link className="button button-dark" href="/shop" style={{ marginTop: 20 }}>Start Shopping</Link>
      </div>
    );
  return (
    <>
      <h1 className="page-title">Shopping Cart</h1>
      {items.map((i) => (
        <div className="cart-row" key={i.id}>
          <img src={i.image} alt={i.name} />
          <div>
            <Link href={`/products/${i.slug}`}><b>{i.name}</b></Link>
            <div className="muted">{taka(i.price)}</div>
            <div className="qty small">
              <button aria-label="Decrease quantity" onClick={() => setQty(i.id, i.qty - 1)}>−</button><CartQuantityEditor qty={i.qty} stock={i.stock} onCommit={(qty) => setQty(i.id, qty)} /><button aria-label="Increase quantity" onClick={() => setQty(i.id, i.qty + 1)}>+</button>
            </div>
          </div>
          <div className="cart-line">
            <b>{taka(i.price * i.qty)}</b>
            <button aria-label="Remove" onClick={() => remove(i.id)}><Trash2 size={16} /></button>
          </div>
        </div>
      ))}
      <div className="cart-total">
        <div><span>Subtotal</span><b>{taka(subtotal)}</b></div>
        <p className="muted">Delivery charge will be added at checkout.</p>
        <Link href="/checkout" className="button button-dark" style={{ width: '100%' }}>Go to Checkout</Link>
      </div>
    </>
  );
}
