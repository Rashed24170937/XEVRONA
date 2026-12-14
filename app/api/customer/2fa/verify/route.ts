import { isTrustedSameOrigin } from '@/lib/request-security';
import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { createCustomerSession, getCustomer, customerCodeHash } from '@/lib/customer-auth';
const schema=z.object({code:z.string().regex(/^\d{6}$/),enabled:z.boolean()});
export async function POST(req:Request){
 if(!isTrustedSameOrigin(req))return NextResponse.json({error:'Invalid request origin.'},{status:403});
 const customer=await getCustomer();if(!customer)return NextResponse.json({error:'Unauthorized'},{status:401});
 const p=schema.safeParse(await req.json().catch(()=>null));if(!p.success)return NextResponse.json({error:'Enter the 6-digit code.'},{status:400});
 const email='customer-2fa:'+customer.id;const otp=await prisma.customerOtpCode.findFirst({where:{email,used:false,expiresAt:{gt:new Date()}},orderBy:{createdAt:'desc'}});
 if(!otp||otp.attempts>=5)return NextResponse.json({error:'Code expired. Request another.'},{status:401});
 const a=Buffer.from(customerCodeHash(email,p.data.code)),b=Buffer.from(otp.codeHash);
 if(a.length!==b.length||!crypto.timingSafeEqual(a,b)){await prisma.customerOtpCode.update({where:{id:otp.id},data:{attempts:{increment:1}}});return NextResponse.json({error:'Incorrect code.'},{status:401});}
 const changed=await prisma.$transaction(async tx=>{const used=await tx.customerOtpCode.updateMany({where:{id:otp.id,used:false,expiresAt:{gt:new Date()},attempts:{lt:5}},data:{used:true}});if(used.count!==1)return false;await tx.customer.update({where:{id:customer.id},data:{twoFactorEnabled:p.data.enabled,sessionVersion:{increment:1}}});return true;});
 if(!changed)return NextResponse.json({error:'Code expired or already used.'},{status:401});
 await createCustomerSession(customer.id);
 return NextResponse.json({ok:true,enabled:p.data.enabled});
}