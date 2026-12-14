import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import crypto from 'crypto';
import { cookies } from 'next/headers';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { CUSTOMER_SECOND_FACTOR_COOKIE, createCustomerSecondFactorChallenge, createCustomerSession, customerCodeHash, normalizeEmail, verifyCustomerSecondFactorChallenge } from '@/lib/customer-auth';
import { mailLayout, sendMail } from '@/lib/mail';
const schema=z.object({email:z.string().email(),code:z.string().regex(/^\d{6}$/),name:z.string().trim().min(1).max(80).optional()});
export async function POST(req:Request){
 if(!isTrustedSameOrigin(req))return NextResponse.json({error:'Invalid request origin.'},{status:403});
 const p=schema.safeParse(await req.json().catch(()=>null));if(!p.success)return NextResponse.json({error:'Enter the 6-digit code'},{status:400});
 const email=normalizeEmail(p.data.email);
 const otp=await prisma.customerOtpCode.findFirst({where:{email,used:false,expiresAt:{gt:new Date()}},orderBy:{createdAt:'desc'}});
 if(!otp||otp.attempts>=5)return NextResponse.json({error:'Code expired. Request a new one.'},{status:401});
 const a=Buffer.from(customerCodeHash(email,p.data.code)),b=Buffer.from(otp.codeHash);
 if(a.length!==b.length||!crypto.timingSafeEqual(a,b)){await prisma.customerOtpCode.update({where:{id:otp.id},data:{attempts:{increment:1}}});return NextResponse.json({error:'Incorrect code'},{status:401});}
 const customer=await prisma.customer.upsert({where:{email},create:{email,name:p.data.name||email.split('@')[0]},update:p.data.name?{name:p.data.name}:{}});
 const consumed=await prisma.customerOtpCode.updateMany({where:{id:otp.id,used:false,expiresAt:{gt:new Date()},attempts:{lt:5}},data:{used:true}});
 if(consumed.count!==1)return NextResponse.json({error:'Code expired or already used.'},{status:401});
 const jar=await cookies();const challenge=jar.get(CUSTOMER_SECOND_FACTOR_COOKIE)?.value;
 const secondFactorSatisfied=await verifyCustomerSecondFactorChallenge(challenge,customer.id);
 if(customer.twoFactorEnabled&&!secondFactorSatisfied){
  const code=String(crypto.randomInt(100000,1000000));
  await prisma.customerOtpCode.updateMany({where:{email,used:false},data:{used:true}});
  await prisma.customerOtpCode.create({data:{email,codeHash:customerCodeHash(email,code),expiresAt:new Date(Date.now()+5*60*1000)}});
  try{await sendMail({to:email,subject:'Your XEVRONA second-step verification code',html:mailLayout('Additional sign-in verification',`<p>Enter this second code to finish signing in:</p><p style="font-size:34px;letter-spacing:10px;font-weight:700;background:#efeee9;padding:14px 18px;display:inline-block">${code}</p><p>This code expires in 5 minutes. Do not share it.</p>`)});}catch(e){console.error('2FA mail failed',e);return NextResponse.json({error:'Could not send second verification code.'},{status:503});}
  const challengeToken=await createCustomerSecondFactorChallenge(customer.id);
  const res=NextResponse.json({ok:true,secondFactorRequired:true});res.cookies.set(CUSTOMER_SECOND_FACTOR_COOKIE,challengeToken,{httpOnly:true,secure:process.env.NODE_ENV==='production',sameSite:'lax',path:'/',maxAge:300});return res;
 }
 jar.delete(CUSTOMER_SECOND_FACTOR_COOKIE);await createCustomerSession(customer.id);return NextResponse.json({ok:true,redirect:'/account'});
}