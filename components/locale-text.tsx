'use client';
import { cloneElement, isValidElement, type ReactNode } from 'react';
import { useLocale } from './locale-provider';

function translateNode(node: ReactNode, t: (value: string) => string): ReactNode {
  if (typeof node === 'string') {
    const match = node.match(/^(\\s*)([\\s\\S]*?)(\\s*)$/);
    if (!match || !match[2]) return node;
    return `${match[1]}${t(match[2])}${match[3]}`;
  }
  if (Array.isArray(node)) return node.map((child) => translateNode(child, t));
  if (isValidElement(node)) return cloneElement(node, undefined, translateNode((node.props as { children?: ReactNode }).children, t));
  return node;
}
export function LocaleText({ children }: { children: ReactNode }) {
  const { t } = useLocale();
  return <>{translateNode(children, t)}</>;
}
