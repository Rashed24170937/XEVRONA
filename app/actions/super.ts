'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { audit } from '@/lib/audit';
import { hashPassword } from '@/lib/password';
import { BOOLEAN_SETTINGS, SETTING_DEFAULTS, type SettingKey } from '@/lib/settings';

const str = (fd: FormData, k: string) => String(fd.get(k) ?? '').trim();

const PRODUCT_PERMISSION_FIELDS = [
  'canReadProducts',
  'canCreateProducts',
  'canEditProducts',
  'canPublishProducts',
  'canArchiveProducts',
  'canDeleteProducts',
  'canManageInventory',
] as const;

const ADMIN_PERMISSION_FIELDS = [
  ...PRODUCT_PERMISSION_FIELDS,
  'canReadOrders',
  'canManageOrders',
  'canReadCustomers',
  'canManageAnnouncements',
] as const;

export async function addStaff(fd: FormData) {
  const me = await requireStaff('super');
  const email = str(fd, 'email').toLowerCase();
  const name = str(fd, 'name') || email.split('@')[0];
  const role = str(fd, 'role') === 'SUPER_ADMIN' ? 'SUPER_ADMIN' : 'ADMIN';
  const permissions = Object.fromEntries(ADMIN_PERMISSION_FIELDS.map((key) => [key, role === 'ADMIN' && fd.get(key) === 'on'])) as Record<(typeof ADMIN_PERMISSION_FIELDS)[number], boolean>;
  const canManageProducts = PRODUCT_PERMISSION_FIELDS.some((key) => permissions[key]);
  const password = str(fd, 'password');
  if (!/^\S+@\S+\.\S+$/.test(email) || password.length < 12 || password.length > 128) return;
  const existing = await prisma.staff.findUnique({ where: { email } });
  if (existing) redirect('/super/team?error=member-exists');
  const passwordHash = await hashPassword(password);
  await prisma.staff.create({
    data: { email, name, role, active: true, canManageProducts, ...permissions, passwordHash },
  });
  await audit(me.email, 'Team member added', `${email} (${role})`);
  revalidatePath('/super/team');
}

export async function saveStaffPermissions(fd: FormData) {
  const me = await requireStaff('super');
  const id = str(fd, 'id');
  const member = await prisma.staff.findUnique({ where: { id } });
  if (!member || member.role !== 'ADMIN' || member.id === me.id) return;
  const permissions = Object.fromEntries(ADMIN_PERMISSION_FIELDS.map((key) => [key, fd.get(key) === 'on'])) as Record<(typeof ADMIN_PERMISSION_FIELDS)[number], boolean>;
  const canManageProducts = PRODUCT_PERMISSION_FIELDS.some((key) => permissions[key]);
  await prisma.staff.update({ where: { id }, data: { canManageProducts, ...permissions } });
  const enabled = ADMIN_PERMISSION_FIELDS.filter((key) => permissions[key]).join(', ') || 'none';
  await audit(me.email, 'Admin permissions updated', `${member.email}: ${enabled}`);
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
