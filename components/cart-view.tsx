'use client';
import Link from 'next/link';
import { Trash2 } from 'lucide-react';
import { useCart } from './cart-store';
import { taka } from '@/lib/format';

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
              <button onClick={() => setQty(i.id, i.qty - 1)}>−</button><span>{i.qty}</span><button onClick={() => setQty(i.id, i.qty + 1)}>+</button>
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
