import crypto from 'node:crypto';
import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { getStaff, hasRecentStaffStepUp } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { mailLayout, sendMail } from '@/lib/mail';
import { audit } from '@/lib/audit';

const schema = z.object({ id: z.string().min(1) });
function hashCode(id: string, code: string) {
  const secret = process.env.AUTH_SECRET;
  if (!secret || secret.length < 32) throw new Error('AUTH_SECRET is not configured');
  return crypto.createHmac('sha256', secret).update('staff-recovery:' + id + ':' + code).digest('hex');
}

export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const approver = await getStaff();
  if (!approver || approver.role !== 'SUPER_ADMIN') return NextResponse.json({ error: 'Super Admin access required.' }, { status: 403 });
  if (!await hasRecentStaffStepUp(approver.id, approver.sessionVersion)) {
    return NextResponse.json({ error: 'Complete passkey step-up verification before approving recovery.' }, { status: 403 });
  }
  if (!approver.lastLoginAt || Date.now() - approver.lastLoginAt.getTime() > 10 * 60 * 1000) {
    return NextResponse.json({ error: 'Sign in again before approving recovery.' }, { status: 403 });
  }
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Invalid recovery request.' }, { status: 400 });

  const request = await prisma.staffRecoveryRequest.findUnique({
    where: { id: parsed.data.id },
    include: { target: true },
  });
  if (!request || request.status !== 'PENDING' || request.expiresAt <= new Date()) {
    return NextResponse.json({ error: 'Recovery request is expired or unavailable.' }, { status: 404 });
  }
  if (request.requesterStaffId === approver.id || request.targetStaffId === approver.id) {
    return NextResponse.json({ error: 'A different Super Admin must approve this request.' }, { status: 403 });
  }
  if (!request.target.active || request.target.role !== 'SUPER_ADMIN') {
    return NextResponse.json({ error: 'The target account is not an active Super Admin.' }, { status: 409 });
  }

  const code = String(crypto.randomInt(10_000_000, 100_000_000));
  const now = new Date();
  const approved = await prisma.staffRecoveryRequest.updateMany({
    where: { id: request.id, status: 'PENDING', expiresAt: { gt: now }, requesterStaffId: { not: approver.id } },
    data: {
      status: 'APPROVED', approverStaffId: approver.id, codeHash: hashCode(request.id, code),
      attempts: 0, approvedAt: now, expiresAt: new Date(now.getTime() + 15 * 60 * 1000),
    },
  });
  if (approved.count !== 1) return NextResponse.json({ error: 'Another approver already handled this request.' }, { status: 409 });

  try {
    await sendMail({
      to: request.target.email,
      subject: 'XEVRONA Super Admin passkey recovery code',
      html: mailLayout('Passkey recovery approved', `<p>A second Super Admin approved your passkey recovery request.</p><p>Your one-time recovery code:</p><p style="font-size:32px;letter-spacing:8px;font-weight:bold">${code}</p><p>Valid for 15 minutes and usable once. Enter it in your signed-in Super Admin security settings. If you did not request this, contact another Super Admin immediately.</p>`),
    });
  } catch {
    await prisma.staffRecoveryRequest.updateMany({ where: { id: request.id, status: 'APPROVED', approverStaffId: approver.id }, data: { status: 'EXPIRED', codeHash: null } });
    return NextResponse.json({ error: 'Could not deliver the recovery code. The approval has been invalidated.' }, { status: 503 });
  }

  await audit(approver.email, 'Super Admin passkey recovery approved', request.id);
  return NextResponse.json({ ok: true });
}
