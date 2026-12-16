import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { cookies } from 'next/headers';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { createCustomerChallenge, createCustomerSession, customerCodeHash } from '@/lib/customer-auth';
import { checkPhoneVerification } from '@/lib/twilio-verify';
import { mailLayout, sendMail } from '@/lib/mail';

export const dynamic = 'force-dynamic';

const schema = z.object({
  phone: z.string().trim().regex(/^\+[1-9]\d{7,14}$/),
  code: z.string().trim().regex(/^\d{4,10}$/),
});

export async function POST(req: Request) {
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json({ error: 'Enter the phone number and verification code.' }, { status: 400 });
  }

  const { phone, code } = parsed.data;
  try {
    const approved = await checkPhoneVerification(phone, code);
    if (!approved) {
      return NextResponse.json({ error: 'Incorrect or expired verification code.' }, { status: 401 });
    }

    const matches = await prisma.customer.findMany({
      where: { phone },
      select: { id: true, email: true, twoFactorEnabled: true },
      take: 2,
    });
    // Ambiguous legacy phone numbers must not be allowed to sign in.
    if (matches.length !== 1) {
      return NextResponse.json({ error: 'This phone number is not linked to an eligible account.' }, { status: 401 });
    }

    const customer = matches[0];
    if (customer.twoFactorEnabled) {
      const email = customer.email;
      const secondCode = String(crypto.randomInt(100000, 1000000));
      await prisma.customerOtpCode.updateMany({
        where: { email, used: false },
        data: { used: true },
      });
      await prisma.customerOtpCode.create({
        data: {
          email,
          codeHash: customerCodeHash(email, secondCode),
          expiresAt: new Date(Date.now() + 5 * 60 * 1000),
        },
      });
      try {
        await sendMail({
          to: email,
          subject: 'Your XEVRONA additional sign-in code',
          html: mailLayout(
            'Additional sign-in verification',
            `<p>Enter this second code to finish signing in:</p><p style="font-size:34px;letter-spacing:10px;font-weight:700;background:#efeee9;padding:14px 18px;display:inline-block">${secondCode}</p><p>This code expires in 5 minutes. Do not share it.</p>`,
          ),
        });
      } catch (error) {
        await prisma.customerOtpCode.updateMany({
          where: { email, codeHash: customerCodeHash(email, secondCode), used: false },
          data: { used: true },
        });
        console.error('Phone sign-in second-factor email failed', error);
        return NextResponse.json({ error: 'Could not send the additional verification code.' }, { status: 503 });
      }

      const response = NextResponse.json({
        ok: true,
        secondFactorRequired: true,
        email,
      });
      response.cookies.set('xv_customer_2fa', await createCustomerChallenge(customer.id), {
        httpOnly: true,
        secure: process.env.NODE_ENV === 'production',
        sameSite: 'lax',
        path: '/',
        maxAge: 300,
      });
      return response;
    }

    const jar = await cookies();
    jar.delete('xv_customer_2fa');
    await createCustomerSession(customer.id);
    await prisma.customerAccountLog.create({
      data: {
        customerId: customer.id,
        event: 'SIGN_IN',
        detail: 'Phone SMS OTP sign-in',
        phone,
      },
    });
    return NextResponse.json({ ok: true, redirect: '/' });
  } catch (error) {
    console.error('Customer phone sign-in verification failed', error);
    return NextResponse.json(
      { error: 'Could not verify this phone number. Please try again.' },
      { status: 503 },
    );
  }
}
