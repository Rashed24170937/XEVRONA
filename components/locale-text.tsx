'use client';
import { cloneElement, isValidElement, type ReactNode } from 'react';
import { useLocale } from './locale-provider';

function translateNode(node: ReactNode, t: (value: string) => string): ReactNode {
  if (typeof node === 'string') return t(node);
  if (Array.isArray(node)) return node.map((child, index) => <span key={index}>{translateNode(child, t)}</span>);
  if (isValidElement(node)) return cloneElement(node, undefined, translateNode((node.props as { children?: ReactNode }).children, t));
  return node;
}
export function LocaleText({ children }: { children: ReactNode }) {
  const { t } = useLocale();
  return <>{translateNode(children, t)}</>;
}
