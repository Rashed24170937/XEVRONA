import { isTrustedSameOrigin } from '@/lib/request-security';
import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';
import { getCustomer, customerCodeHash } from '@/lib/customer-auth';
import { mailLayout, sendMail } from '@/lib/mail';
export async function POST(req:Request){
 if(!isTrustedSameOrigin(req))return NextResponse.json({error:'Invalid request origin.'},{status:403});
 const customer=await getCustomer();if(!customer)return NextResponse.json({error:'Unauthorized'},{status:401});
 const body=await req.json().catch(()=>({}));const enabled=body.enabled;
 if(typeof enabled!=='boolean')return NextResponse.json({error:'Invalid request'},{status:400});
 if(enabled===customer.twoFactorEnabled)return NextResponse.json({ok:true,enabled});
 const email='customer-2fa:'+customer.id;const recent=await prisma.customerOtpCode.count({where:{email,createdAt:{gt:new Date(Date.now()-10*60*1000)}}});
 if(recent>=3)return NextResponse.json({error:'Too many requests. Try again in 10 minutes.'},{status:429});
 const code=String(crypto.randomInt(100000,1000000));
 await prisma.customerOtpCode.updateMany({where:{email,used:false},data:{used:true}});
 await prisma.customerOtpCode.create({data:{email,codeHash:customerCodeHash(email,code),expiresAt:new Date(Date.now()+5*60*1000)}});
 try{await sendMail({to:customer.email,subject:'Confirm XEVRONA 2FA setting',html:mailLayout(enabled?'Enable two-factor authentication':'Disable two-factor authentication',`<p>Use this code to confirm your choice:</p><p style="font-size:32px;letter-spacing:8px;font-weight:bold">${code}</p><p>Valid for 5 minutes. If you did not request this, ignore this email.</p>`)});}catch{return NextResponse.json({error:'Could not send verification email.'},{status:503});}
 return NextResponse.json({ok:true});
}