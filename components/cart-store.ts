'use client';
import { useCallback, useEffect, useState } from 'react';

export type CartItem = { id: string; slug: string; name: string; price: number; image: string; qty: number; stock: number };

const KEY = 'xv_cart';
const read = (): CartItem[] => {
  try { return JSON.parse(localStorage.getItem(KEY) || '[]'); } catch { return []; }
};
const write = (items: CartItem[]) => {
  localStorage.setItem(KEY, JSON.stringify(items));
  window.dispatchEvent(new Event('xv-cart'));
};

export function useCart() {
  const [items, setItems] = useState<CartItem[]>([]);
  const [ready, setReady] = useState(false);

  useEffect(() => {
    const sync = () => setItems(read());
    sync();
    setReady(true);
    window.addEventListener('xv-cart', sync);
    window.addEventListener('storage', sync);
    return () => {
      window.removeEventListener('xv-cart', sync);
      window.removeEventListener('storage', sync);
    };
  }, []);

  const add = useCallback((item: Omit<CartItem, 'qty'>, qty = 1) => {
    const cur = read();
    const found = cur.find((i) => i.id === item.id);
    if (found) found.qty = Math.min(found.qty + qty, item.stock, 100);
    else cur.push({ ...item, qty: Math.min(qty, item.stock, 100) });
    write(cur);
  }, []);
  const setQty = useCallback((id: string, qty: number) => {
    write(read().map((i) => (i.id === id ? { ...i, qty: Math.max(1, Math.min(qty, i.stock, 100)) } : i)));
  }, []);
  const remove = useCallback((id: string) => write(read().filter((i) => i.id !== id)), []);
  const clear = useCallback(() => write([]), []);

  const count = items.reduce((a, i) => a + i.qty, 0);
  const subtotal = items.reduce((a, i) => a + i.qty * i.price, 0);
  return { items, ready, add, setQty, remove, clear, count, subtotal };
}
