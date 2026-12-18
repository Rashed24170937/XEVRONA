'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { audit } from '@/lib/audit';

const str = (fd: FormData, key: string) => String(fd.get(key) ?? '').trim();

export async function saveAnnouncement(fd: FormData) {
  const staff = await requireStaff('admin');
  if (staff.role !== 'ADMIN' && staff.role !== 'SUPER_ADMIN') redirect('/admin');
  const message = str(fd, 'announcement').slice(0, 240);
  const messageBn = str(fd, 'announcementBn').slice(0, 240);
  const type = ['DISCOUNT', 'COUPON', 'URGENT', 'INFO'].includes(str(fd, 'announcementType')) ? str(fd, 'announcementType') : 'INFO';
  const link = str(fd, 'announcementLink');
  const enabled = fd.get('announcementEnabled') === 'on';
  if (link && !/^https:\/\//i.test(link) && (!link.startsWith('/') || link.startsWith('//'))) {
    redirect('/admin/announcements?error=link');
  }
  if (enabled && !message && !messageBn) redirect('/admin/announcements?error=message');

  const values: Record<string, string> = {
    announcement: message,
    announcementBn: messageBn,
    announcementType: type,
    announcementLink: link,
    announcementEnabled: enabled ? 'true' : 'false',
  };
  await prisma.$transaction(Object.entries(values).map(([key, value]) =>
    prisma.setting.upsert({ where: { key }, update: { value }, create: { key, value } })
  ));
  await audit(staff.email, 'Announcement updated', `${type}: ${enabled ? 'published' : 'disabled'}`);
  revalidatePath('/', 'layout');
  revalidatePath('/admin/announcements');
  revalidatePath('/super/settings');
  redirect('/admin/announcements?saved=1');
}
