'use client';
import { useLocale } from './locale-provider';

export function LocaleText({ children }: { children: string }) {
  const { t } = useLocale();
  return <>{t(children)}</>;
}
