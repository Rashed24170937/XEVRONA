import { NextResponse } from 'next/server';
import { SignJWT } from 'jose';
import { cookies } from 'next/headers';
import { z } from 'zod';
import { verifyLoginCode } from '@/lib/otp';
import { createStaffSession } from '@/lib/auth';
import { audit } from '@/lib/audit';
const schema=z.object({email:z.string().email(),code:z.string().regex(/^\d{6}$/),portal:z.enum(['admin','super'])});
function authKey(){const v=process.env.AUTH_SECRET;if(!v||v.length<32)throw new Error('AUTH_SECRET missing');return new TextEncoder().encode(v)}
export async function POST(req:Request){const p=schema.safeParse(await req.json().catch(()=>null));if(!p.success)return NextResponse.json({error:'Enter the 6-digit code'},{status:400});const staff=await verifyLoginCode(p.data.email,p.data.code,p.data.portal);if(!staff)return NextResponse.json({error:'Wrong or expired code'},{status:401});if(staff.mfaEnabled){const t=await new SignJWT({portal:p.data.portal}).setProtectedHeader({alg:'HS256'}).setIssuer('xevrona-mfa').setAudience('mfa-check').setSubject(staff.id).setIssuedAt().setExpirationTime('5m').sign(authKey());(await cookies()).set('xv_mfa_pending',t,{httpOnly:true,secure:process.env.NODE_ENV==='production',sameSite:'strict',path:'/',maxAge:300});return NextResponse.json({ok:true,mfaRequired:true})}await createStaffSession(staff.id);await audit(staff.email,'Login',p.data.portal==='super'?'Super panel':'Admin Panel');return NextResponse.json({ok:true,redirect:p.data.portal==='super'?'/super':'/admin'})}
