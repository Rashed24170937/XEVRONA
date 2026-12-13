'use server';

import { revalidatePath } from 'next/cache';
import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { audit } from '@/lib/audit';

export async function updateMyProfile(fd: FormData) {
  const staff = await requireStaff('admin');
  const name = String(fd.get('name') ?? '').trim();
  if (name.length < 2 || name.length > 80) return;
  await prisma.staff.update({ where: { id: staff.id }, data: { name } });
  await audit(staff.email, 'Profile updated', 'Display name changed');
  revalidatePath('/admin/profile');
  revalidatePath('/super/profile');
  revalidatePath('/admin');
  revalidatePath('/super');
}
