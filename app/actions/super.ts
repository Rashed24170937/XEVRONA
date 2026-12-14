'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { prisma } from '@/lib/prisma';
import { hasRecentStaffStepUp, requireStaff } from '@/lib/auth';
import { audit } from '@/lib/audit';
import { hashPassword } from '@/lib/password';
import { BOOLEAN_SETTINGS, SETTING_DEFAULTS, type SettingKey } from '@/lib/settings';

const str = (fd: FormData, k: string) => String(fd.get(k) ?? '').trim();

async function requireSuperStepUp() {
  const me = await requireStaff('super');
  if (!await hasRecentStaffStepUp(me.id, me.sessionVersion)) redirect('/super/settings?stepUp=required');
  return me;
}

export async function addStaff(fd: FormData) {
  const me = await requireSuperStepUp();
  const email = str(fd, 'email').toLowerCase();
  const name = str(fd, 'name') || email.split('@')[0];
  const role = str(fd, 'role') === 'SUPER_ADMIN' ? 'SUPER_ADMIN' : 'ADMIN';
  const canManageProducts = role === 'ADMIN' && fd.get('canManageProducts') === 'on';
  const password = str(fd, 'password');
  if (!/^\S+@\S+\.\S+$/.test(email) || password.length < 12 || password.length > 128) return;
  const passwordHash = await hashPassword(password);
  await prisma.staff.upsert({ where: { email }, update: { name, role, active: true, canManageProducts, passwordHash, sessionVersion: { increment: 1 } }, create: { email, name, role, canManageProducts, passwordHash } });
  await audit(me.email, 'Team member added', `${email} (${role})`);
  revalidatePath('/super/team');
}

export async function toggleProductPermission(fd: FormData) {
  const me = await requireSuperStepUp();
  const id = str(fd, 'id');
  const s = await prisma.staff.findUnique({ where: { id } });
  if (!s || s.role !== 'ADMIN') return;
  const enabled = fd.get('enabled') === 'true';
  await prisma.staff.update({ where: { id }, data: { canManageProducts: enabled } });
  await audit(me.email, enabled ? 'Product management enabled' : 'Product management disabled', s.email);
  revalidatePath('/super/team');
}

export async function toggleStaff(fd: FormData) {
  const me = await requireSuperStepUp();
  const s = await prisma.staff.findUnique({ where: { id: str(fd, 'id') } });
  if (!s || s.id === me.id) return; // Cannot disable yourself
  if (s.role === 'SUPER_ADMIN' && s.active) {
    const activeSuperAdmins = await prisma.staff.count({ where: { role: 'SUPER_ADMIN', active: true } });
    if (activeSuperAdmins <= 1) return; // Preserve at least one active Super Admin.
  }
  await prisma.staff.update({ where: { id: s.id }, data: { active: !s.active, sessionVersion: { increment: 1 } } });
  await audit(me.email, s.active ? 'Access disabled' : 'Access enabled', s.email);
  revalidatePath('/super/team');
}

export async function deleteStaff(fd: FormData) {
  const me = await requireSuperStepUp();
  const s = await prisma.staff.findUnique({ where: { id: str(fd, 'id') } });
  if (!s || s.id === me.id) return;
  if (s.role === 'SUPER_ADMIN' && s.active) {
    const activeSuperAdmins = await prisma.staff.count({ where: { role: 'SUPER_ADMIN', active: true } });
    if (activeSuperAdmins <= 1) return; // Preserve at least one active Super Admin.
  }
  await prisma.staff.delete({ where: { id: s.id } });
  await audit(me.email, 'Team member deleted', s.email);
  revalidatePath('/super/team');
}

export async function saveSettings(fd: FormData) {
  const me = await requireSuperStepUp();
  for (const key of Object.keys(SETTING_DEFAULTS) as SettingKey[]) {
    const value = BOOLEAN_SETTINGS.includes(key) ? (fd.get(key) === 'on' ? 'true' : 'false') : str(fd, key);
    await prisma.setting.upsert({ where: { key }, update: { value }, create: { key, value } });
  }
  await audit(me.email, 'Settings changed');
  revalidatePath('/', 'layout');
}
