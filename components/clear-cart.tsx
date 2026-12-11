'use client';
import { useEffect } from 'react';
import { useCart } from './cart-store';

export function ClearCart() {
  const { clear } = useCart();
  useEffect(() => { clear(); }, [clear]);
  return null;
}
