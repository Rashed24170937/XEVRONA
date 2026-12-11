import { cache } from 'react';
import { prisma } from './prisma';

export const SETTING_DEFAULTS = {
  storeName: 'XEVRONA',
  tagline: 'Online shop for curated premium products',
  phone: '01XXXXXXXXX',
  whatsapp: '',
  email: 'support@xevrona.shop',
  address: 'Dhaka, Bangladesh',
  facebook: '',
  announcement: 'Cash on delivery available across Bangladesh',
  shipInside: '70',
  shipOutside: '130',
  freeShipOver: '0',
  codEnabled: 'true',
  sslEnabled: 'false',
  bkashEnabled: 'false',
  bkashNumber: '',
  nagadEnabled: 'false',
  nagadNumber: '',
} as const;

export type SettingKey = keyof typeof SETTING_DEFAULTS;
export type Settings = Record<SettingKey, string>;
export const BOOLEAN_SETTINGS: SettingKey[] = ['codEnabled', 'sslEnabled', 'bkashEnabled', 'nagadEnabled'];

export const getSettings = cache(async (): Promise<Settings> => {
  const merged: Record<string, string> = { ...SETTING_DEFAULTS };
  try {
    const rows = await prisma.setting.findMany();
    for (const r of rows) if (r.key in merged) merged[r.key] = r.value;
  } catch (e) {
    console.error('settings load failed', e);
  }
  return merged as Settings;
});
