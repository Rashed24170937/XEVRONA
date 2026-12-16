import { NextResponse } from 'next/server';
import { z } from 'zod';
import { getStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';

const schema = z.object({
  action: z.enum(['register', 'unregister']),
  token: z.string().trim().min(20).max(4096).regex(/^[A-Za-z0-9_:\-.]+$/),
  platform: z.enum(['android', 'ios']).optional(),
});

export async function POST(request: Request) {
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });

  const parsed = schema.safeParse(await request.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Invalid notification device token.' }, { status: 400 });

  const { action, token, platform } = parsed.data;
  if (action === 'unregister') {
    await prisma.mobilePushToken.deleteMany({ where: { token, staffId: staff.id } });
    return NextResponse.json({ ok: true });
  }
  if (!platform) return NextResponse.json({ error: 'Device platform is required.' }, { status: 400 });

  await prisma.mobilePushToken.upsert({
    where: { token },
    update: { customerId: null, staffId: staff.id, platform, lastSeenAt: new Date() },
    create: { token, staffId: staff.id, platform },
  });
  return NextResponse.json({ ok: true });
}
