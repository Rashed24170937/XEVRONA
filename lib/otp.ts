import crypto from 'crypto';
import { prisma } from './prisma';
import { otpMail, sendMail } from './mail';

const hash = (email: string, code: string, portal: Portal) => {
  const secret = process.env.AUTH_SECRET;
  if (!secret || secret.length < 32) throw new Error('AUTH_SECRET must be configured with at least 32 characters');
  return crypto.createHash('sha256').update(`${portal}:${email}:${code}:${secret}`).digest('hex');
};

type Portal = 'admin' | 'super';

// The same response is returned even if the email is not authorised, so nobody can probe admin emails
export async function requestLoginCode(emailRaw: string, portal: Portal) {
  const email = emailRaw.trim().toLowerCase();
  const staff = await prisma.staff.findUnique({ where: { email } });
  if (!staff || !staff.active) return;
  if (portal === 'super' && staff.role !== 'SUPER_ADMIN') return;

  const recent = await prisma.otpCode.count({
    where: { email, createdAt: { gt: new Date(Date.now() - 10 * 60 * 1000) } },
  });
  if (recent >= 3) return;

  const code = String(crypto.randomInt(100000, 1000000));
  await prisma.otpCode.deleteMany({ where: { createdAt: { lt: new Date(Date.now() - 24 * 3600 * 1000) } } });
  await prisma.otpCode.updateMany({ where: { email, used: false }, data: { used: true } });
  await prisma.otpCode.create({
    data: { email, codeHash: hash(email, code, portal), expiresAt: new Date(Date.now() + 10 * 60 * 1000) },
  });

  try {
    await sendMail({ to: email, subject: `XEVRONA login code: ${code}`, html: otpMail(code, staff.name) });
  } catch (e) {
    await prisma.otpCode.updateMany({ where: { email, codeHash: hash(email, code, portal), used: false }, data: { used: true } });
    console.error('OTP mail failed', e);
    throw new Error('Unable to deliver login code');
  }
}

export async function verifyLoginCode(emailRaw: string, code: string, portal: Portal) {
  const email = emailRaw.trim().toLowerCase();
  const staff = await prisma.staff.findUnique({ where: { email } });
  if (!staff || !staff.active) return null;
  if (portal === 'super' && staff.role !== 'SUPER_ADMIN') return null;

  const otp = await prisma.otpCode.findFirst({
    where: { email, used: false, expiresAt: { gt: new Date() } },
    orderBy: { createdAt: 'desc' },
  });
  if (!otp || otp.attempts >= 5) return null;

  const a = Buffer.from(hash(email, code.trim(), portal));
  const b = Buffer.from(otp.codeHash);
  const ok = a.length === b.length && crypto.timingSafeEqual(a, b);

  if (!ok) {
    // Conditional update prevents concurrent requests from exceeding the attempt limit.
    await prisma.otpCode.updateMany({
      where: { id: otp.id, used: false, expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
      data: { attempts: { increment: 1 } },
    });
    return null;
  }

  // Atomically consume the OTP: only one concurrent verification can create a session.
  const consumed = await prisma.otpCode.updateMany({
    where: { id: otp.id, used: false, expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
    data: { used: true },
  });
  if (consumed.count !== 1) return null;

  await prisma.staff.update({ where: { id: staff.id }, data: { lastLoginAt: new Date() } });
  return staff;
}
