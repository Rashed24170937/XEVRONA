import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { getCustomer, customerCodeHash } from '@/lib/customer-auth';
const schema=z.object({code:z.string().regex(/^\d{6}$/),enabled:z.boolean()});
export async function POST(req:Request){
 const customer=await getCustomer();if(!customer)return NextResponse.json({error:'Unauthorized'},{status:401});
 const p=schema.safeParse(await req.json().catch(()=>null));if(!p.success)return NextResponse.json({error:'Enter the 6-digit code.'},{status:400});
 const email='customer-2fa:'+customer.id;const otp=await prisma.customerOtpCode.findFirst({where:{email,used:false,expiresAt:{gt:new Date()}},orderBy:{createdAt:'desc'}});
 if(!otp||otp.attempts>=5)return NextResponse.json({error:'Code expired. Request another.'},{status:401});
 const a=Buffer.from(customerCodeHash(email,p.data.code)),b=Buffer.from(otp.codeHash);
 if(a.length!==b.length||!crypto.timingSafeEqual(a,b)){await prisma.customerOtpCode.update({where:{id:otp.id},data:{attempts:{increment:1}}});return NextResponse.json({error:'Incorrect code.'},{status:401});}
 await prisma.$transaction([prisma.customerOtpCode.update({where:{id:otp.id},data:{used:true}}),prisma.customer.update({where:{id:customer.id},data:{twoFactorEnabled:p.data.enabled}})]);
 return NextResponse.json({ok:true,enabled:p.data.enabled});
}