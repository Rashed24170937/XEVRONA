import { NextResponse } from 'next/server';
import { SignJWT,jwtVerify } from 'jose';
import { cookies } from 'next/headers';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { createStaffSession } from '@/lib/auth';
import { consumeRecoveryCode,decryptSecret,verifyTotp } from '@/lib/mfa';
import { audit } from '@/lib/audit';
const schema=z.object({code:z.string().min(6).max(32)});
function key(){const v=process.env.AUTH_SECRET;if(!v||v.length<32)throw new Error('AUTH_SECRET missing');return new TextEncoder().encode(v)}
export async function POST(req:Request){const p=schema.safeParse(await req.json().catch(()=>null));if(!p.success)return NextResponse.json({error:'Enter authenticator or recovery code'},{status:400});const jar=await cookies(),token=jar.get('xv_mfa_pending')?.value;if(!token)return NextResponse.json({error:'MFA session expired. Log in again.'},{status:401});let id='';try{const v=await jwtVerify(token,key(),{issuer:'xevrona-mfa',audience:'mfa-check'});id=String(v.payload.sub||'')}catch{return NextResponse.json({error:'MFA session expired. Log in again.'},{status:401})}const staff=await prisma.staff.findUnique({where:{id}});if(!staff||!staff.active||!staff.mfaEnabled||!staff.totpSecretEnc)return NextResponse.json({error:'MFA account unavailable'},{status:401});let valid=false;if(/^\d{6}$/.test(p.data.code)){try{valid=verifyTotp(decryptSecret(staff.totpSecretEnc),p.data.code)}catch{return NextResponse.json({error:'MFA configuration error'},{status:500})}}else valid=await consumeRecoveryCode(id,p.data.code);if(!valid)return NextResponse.json({error:'Invalid authenticator or recovery code'},{status:401});jar.delete('xv_mfa_pending');await createStaffSession(id);await audit(staff.email,'MFA verified','TOTP or recovery code');return NextResponse.json({ok:true,redirect:staff.role==='SUPER_ADMIN'?'/super':'/admin'})}
