'use server';

import { revalidatePath } from 'next/cache';
import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { audit } from '@/lib/audit';
import { BOOLEAN_SETTINGS, SETTING_DEFAULTS, type SettingKey } from '@/lib/settings';

const str = (fd: FormData, k: string) => String(fd.get(k) ?? '').trim();

export async function addStaff(fd: FormData) {
  const me = await requireStaff('super');
  const email = str(fd, 'email').toLowerCase();
  const name = str(fd, 'name') || email.split('@')[0];
  const role = str(fd, 'role') === 'SUPER_ADMIN' ? 'SUPER_ADMIN' : 'ADMIN';
  if (!/^\S+@\S+\.\S+$/.test(email)) return;
  await prisma.staff.upsert({ where: { email }, update: { name, role, active: true }, create: { email, name, role } });
  await audit(me.email, 'Team member added', `${email} (${role})`);
  revalidatePath('/super/team');
}

export async function toggleStaff(fd: FormData) {
  const me = await requireStaff('super');
  const s = await prisma.staff.findUnique({ where: { id: str(fd, 'id') } });
  if (!s || s.id === me.id) return; // Cannot disable yourself
  await prisma.staff.update({ where: { id: s.id }, data: { active: !s.active } });
  await audit(me.email, s.active ? 'Access disabled' : 'Access enabled', s.email);
  revalidatePath('/super/team');
}

export async function deleteStaff(fd: FormData) {
  const me = await requireStaff('super');
  const s = await prisma.staff.findUnique({ where: { id: str(fd, 'id') } });
  if (!s || s.id === me.id) return;
  await prisma.staff.delete({ where: { id: s.id } });
  await audit(me.email, 'Team member deleted', s.email);
  revalidatePath('/super/team');
}

export async function saveSettings(fd: FormData) {
  const me = await requireStaff('super');
  for (const key of Object.keys(SETTING_DEFAULTS) as SettingKey[]) {
    const value = BOOLEAN_SETTINGS.includes(key) ? (fd.get(key) === 'on' ? 'true' : 'false') : str(fd, key);
    await prisma.setting.upsert({ where: { key }, update: { value }, create: { key, value } });
  }
  await audit(me.email, 'Settings changed');
  revalidatePath('/', 'layout');
}
